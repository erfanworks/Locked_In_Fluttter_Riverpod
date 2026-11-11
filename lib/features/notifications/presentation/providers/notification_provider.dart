import 'dart:math' as math;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:locked_in/core/services/injection.dart';
import 'package:locked_in/features/notifications/domain/entities/notification_entity.dart';

import '../../domain/usecases/get_notifications_use_case.dart';
import '../../domain/usecases/read_all_notifications_use_case.dart';
import '../../domain/usecases/read_notification_use_case.dart';

enum NotificationStatus { initial, loading, success, failure }

class NotificationState {
  final NotificationStatus status;
  final List<NotificationEntity> items;
  final int unreadCount;
  final int page;
  final int totalPage;
  final bool isLoadingMore;
  final bool isMarkingAll;
  final String? errorMessage;

  const NotificationState({
    this.status = NotificationStatus.initial,
    this.items = const [],
    this.unreadCount = 0,
    this.page = 1,
    this.totalPage = 1,
    this.isLoadingMore = false,
    this.isMarkingAll = false,
    this.errorMessage,
  });

  bool get hasMore => page < totalPage;

  NotificationState copyWith({
    NotificationStatus? status,
    List<NotificationEntity>? items,
    int? unreadCount,
    int? page,
    int? totalPage,
    bool? isLoadingMore,
    bool? isMarkingAll,
    String? errorMessage,
    bool clearError = false,
  }) {
    return NotificationState(
      status: status ?? this.status,
      items: items ?? this.items,
      unreadCount: unreadCount ?? this.unreadCount,
      page: page ?? this.page,
      totalPage: totalPage ?? this.totalPage,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isMarkingAll: isMarkingAll ?? this.isMarkingAll,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class NotificationNotifier extends StateNotifier<NotificationState> {
  final GetNotificationsUseCase _getNotifications;
  final ReadAllNotificationsUseCase _readAll;
  final ReadNotificationUseCase _readOne;

  static const int _pageSize = 10;

  NotificationNotifier({
    required GetNotificationsUseCase getNotifications,
    required ReadAllNotificationsUseCase readAll,
    required ReadNotificationUseCase readOne,
  }) : _getNotifications = getNotifications,
        _readAll = readAll,
        _readOne = readOne,
        super(const NotificationState()) {
    load();
  }

  String _clean(String message) =>
      message.replaceFirst(RegExp(r'^(\s*Exception:\s*)+'), '');

  /// Loads the first page. [silent] keeps the current list visible
  /// (used by pull-to-refresh).
  Future<void> load({bool silent = false}) async {
    if (!silent) {
      state = state.copyWith(
        status: NotificationStatus.loading,
        clearError: true,
      );
    }

    final result = await _getNotifications(page: 1, limit: _pageSize);
    if (!mounted) return;

    result.fold(
          (failure) => state = state.copyWith(
        status: NotificationStatus.failure,
        errorMessage: _clean(failure.message),
      ),
          (data) => state = state.copyWith(
        status: NotificationStatus.success,
        items: data.items,
        unreadCount: data.unreadCount,
        page: data.page,
        totalPage: data.totalPage,
        clearError: true,
      ),
    );
  }

  Future<void> loadMore() async {
    if (state.isLoadingMore ||
        !state.hasMore ||
        state.status != NotificationStatus.success) {
      return;
    }

    state = state.copyWith(isLoadingMore: true);
    final nextPage = (state.items.length ~/ _pageSize) + 1;
    final result = await _getNotifications(page: nextPage, limit: _pageSize);
    if (!mounted) return;

    result.fold(
          (_) => state = state.copyWith(isLoadingMore: false),
          (data) {
        final existingIds = state.items.map((n) => n.id).toSet();
        final fresh = data.items.where((n) => !existingIds.contains(n.id));
        state = state.copyWith(
          isLoadingMore: false,
          items: [...state.items, ...fresh],
          unreadCount: data.unreadCount,
          page: data.page,
          totalPage: data.totalPage,
        );
      },
    );
  }

  /// Removes the notification from the list right away and rolls back if the
  /// request fails.
  Future<void> markAsRead(String id) async {
    final index = state.items.indexWhere((n) => n.id == id);
    if (index == -1) return;

    final wasUnread = !state.items[index].isRead;
    final previous = state;
    final remaining = [...state.items]..removeAt(index);
    state = state.copyWith(
      items: remaining,
      unreadCount: wasUnread
          ? math.max(0, state.unreadCount - 1)
          : state.unreadCount,
    );
    if (!wasUnread) return;

    final result = await _readOne(id);
    if (!mounted) return;
    result.fold((_) => state = previous, (_) {});
  }

  /// Returns an error message when it fails, otherwise null.
  Future<String?> markAllAsRead() async {
    if (state.unreadCount == 0 || state.isMarkingAll) return null;

    state = state.copyWith(isMarkingAll: true);
    final result = await _readAll();
    if (!mounted) return null;

    return result.fold(
          (failure) {
        state = state.copyWith(isMarkingAll: false);
        return _clean(failure.message);
      },
          (_) {
        state = state.copyWith(
          isMarkingAll: false,
          unreadCount: 0,
          items: const [],
          page: 1,
          totalPage: 1,
        );
        return null;
      },
    );
  }
}

final notificationProvider =
StateNotifierProvider.autoDispose<NotificationNotifier, NotificationState>(
      (ref) => NotificationNotifier(
    getNotifications: getIt<GetNotificationsUseCase>(),
    readAll: getIt<ReadAllNotificationsUseCase>(),
    readOne: getIt<ReadNotificationUseCase>(),
  ),
);
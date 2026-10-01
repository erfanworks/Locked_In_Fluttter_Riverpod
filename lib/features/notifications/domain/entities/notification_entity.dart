import 'package:equatable/equatable.dart';

class NotificationEntity extends Equatable {
  final String id;
  final String title;
  final String message;

  /// Backend `filePath` value: booking | payment | general | review | user | subscription
  final String type;
  final bool isRead;
  final String? referenceId;
  final DateTime createdAt;

  const NotificationEntity({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.isRead,
    required this.createdAt,
    this.referenceId,
  });

  NotificationEntity copyWith({bool? isRead}) {
    return NotificationEntity(
      id: id,
      title: title,
      message: message,
      type: type,
      isRead: isRead ?? this.isRead,
      referenceId: referenceId,
      createdAt: createdAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    title,
    message,
    type,
    isRead,
    referenceId,
    createdAt,
  ];
}

class NotificationListEntity extends Equatable {
  final List<NotificationEntity> items;
  final int unreadCount;
  final int page;
  final int totalPage;
  final int total;

  const NotificationListEntity({
    required this.items,
    required this.unreadCount,
    required this.page,
    required this.totalPage,
    required this.total,
  });

  @override
  List<Object?> get props => [items, unreadCount, page, totalPage, total];
}
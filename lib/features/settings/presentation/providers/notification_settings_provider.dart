import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:locked_in/core/services/lock_notification_service.dart';

class NotificationSettingsState {
  final bool lockStarted;
  final bool lockEnded;

  const NotificationSettingsState({
    this.lockStarted = true,
    this.lockEnded = true,
  });

  NotificationSettingsState copyWith({bool? lockStarted, bool? lockEnded}) {
    return NotificationSettingsState(
      lockStarted: lockStarted ?? this.lockStarted,
      lockEnded: lockEnded ?? this.lockEnded,
    );
  }
}

class NotificationSettingsNotifier
    extends StateNotifier<NotificationSettingsState> {
  final LockNotificationService _service = LockNotificationService.instance;

  NotificationSettingsNotifier() : super(const NotificationSettingsState()) {
    _load();
  }

  Future<void> _load() async {
    final started = await _service.isLockStartedEnabled();
    final ended = await _service.isLockEndedEnabled();
    if (!mounted) return;
    state = NotificationSettingsState(lockStarted: started, lockEnded: ended);
  }

  Future<void> setLockStarted(bool value) async {
    state = state.copyWith(lockStarted: value);
    await _service.setLockStartedEnabled(value);
  }

  Future<void> setLockEnded(bool value) async {
    state = state.copyWith(lockEnded: value);
    await _service.setLockEndedEnabled(value);
  }
}

final notificationSettingsProvider =
StateNotifierProvider.autoDispose<
    NotificationSettingsNotifier,
    NotificationSettingsState
>((ref) => NotificationSettingsNotifier());
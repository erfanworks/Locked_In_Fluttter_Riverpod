import 'dart:developer' as dev;
import 'dart:io' show Platform;

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:locked_in/core/network/local_storage.dart';
import 'package:locked_in/features/home/data/models/locked_app_model.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Shows "Lock Started" right away and schedules "Lock Ended" for the moment
/// each lock finishes. Both can be switched off from Settings.
///
/// Every public method swallows its own errors, so a notification problem can
/// never break creating or removing a lock.
class LockNotificationService {
  LockNotificationService._();
  static final LockNotificationService instance = LockNotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
  FlutterLocalNotificationsPlugin();

  Future<void>? _initFuture;
  Future<void>? _permissionFuture;

  static const String _settingsBox = 'settings';
  static const String _androidIcon = 'ic_stat_lock';

  static const String _startedChannelId = 'lock_started';
  static const String _endedChannelId = 'lock_ended';

  // Ids with this bit set belong to "Lock Ended" notifications.
  static const int _endedFlag = 0x40000000;

  // ─── Settings (default: ON) ───────────────────────────────────────────────

  String get _startedKey =>
      '${LocalStorage.userId ?? 'guest'}_notify_lock_started';
  String get _endedKey => '${LocalStorage.userId ?? 'guest'}_notify_lock_ended';

  Future<bool> _isEnabled(String key) async {
    final box = await Hive.openBox(_settingsBox);
    final value = box.get(key);
    return value is bool ? value : true;
  }

  Future<bool> isLockStartedEnabled() => _isEnabled(_startedKey);

  Future<bool> isLockEndedEnabled() => _isEnabled(_endedKey);

  Future<void> setLockStartedEnabled(bool value) async {
    final box = await Hive.openBox(_settingsBox);
    await box.put(_startedKey, value);
  }

  /// Saves the switch, then cancels or re-creates the pending
  /// "Lock Ended" notifications to match it.
  Future<void> setLockEndedEnabled(bool value) async {
    final box = await Hive.openBox(_settingsBox);
    await box.put(_endedKey, value);
    await syncLockEnded();
  }

  // ─── Public API ───────────────────────────────────────────────────────────

  /// Public method to request notification permissions early (e.g. on HomeScreen load).
  Future<void> requestPermission() async {
    await _guard(() async {
      await _ensureInit();
      await _ensurePermission();
    });
  }

  /// Call right after one or more locks were created together.
  Future<void> showLockStarted(List<LockedAppModel> locks) async {
    await _guard(() async {
      if (locks.isEmpty || !await _isEnabled(_startedKey)) return;
      await _ensureInit();
      await _ensurePermission();

      await _plugin.show(
        id: _startedId(),
        title: 'Lock Started',
        body: _startedBody(locks),
        notificationDetails: _details(
          channelId: _startedChannelId,
          channelName: 'Lock started',
        ),
      );
    });
  }

  /// One call for the lock-creation flow: shows "Lock Started", then schedules
  /// the matching "Lock Ended" notifications. Callers should not wait for it
  /// (use `unawaited`) because the first call may show a permission prompt.
  Future<void> onLocksCreated(List<LockedAppModel> locks) async {
    await showLockStarted(locks);
    await syncLockEnded();
  }

  /// Makes the pending "Lock Ended" notifications match the locks that are
  /// active right now. Call after a lock is created, unlocked early, or when
  /// the "Lock Ended" switch changes.
  Future<void> syncLockEnded() async {
    await _guard(() async {
      await _ensureInit();

      final pending = await _plugin.pendingNotificationRequests();
      for (final request in pending) {
        if (_isEndedId(request.id)) {
          await _plugin.cancel(id: request.id);
        }
      }

      if (!await _isEnabled(_endedKey)) return;

      final locks = await _activeLocks();
      if (locks.isEmpty) return;

      await _ensurePermission();
      for (final lock in locks) {
        await _scheduleEnded(lock);
      }
    });
  }

  // ─── Internals ────────────────────────────────────────────────────────────

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } catch (e, stack) {
      dev.log(
        'LockNotificationService error: $e',
        error: e,
        stackTrace: stack,
      );
    }
  }

  /// Runs once, even when several callers ask at the same time.
  Future<void> _ensureInit() => _initFuture ??= _initialize();

  Future<void> _initialize() async {
    tzdata.initializeTimeZones();

    const android = AndroidInitializationSettings(_androidIcon);
    final darwin = DarwinInitializationSettings(
      // Asked later, when the first notification is needed.
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    await _plugin.initialize(
      settings: InitializationSettings(android: android, iOS: darwin),
    );
  }

  /// Asks once; concurrent callers wait for the same answer.
  Future<void> _ensurePermission() =>
      _permissionFuture ??= _requestPermission();

  Future<void> _requestPermission() async {
    if (Platform.isIOS) {
      await _plugin
          .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
      >()
          ?.requestPermissions(alert: true, badge: false, sound: true);
    } else if (Platform.isAndroid) {
      await _plugin
          .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
      >()
          ?.requestNotificationsPermission();
    }
  }

  NotificationDetails _details({
    required String channelId,
    required String channelName,
  }) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        importance: Importance.high,
        priority: Priority.high,
        icon: _androidIcon,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBanner: true,
        presentList: true,
        presentSound: true,
      ),
    );
  }

  Future<void> _scheduleEnded(LockedAppModel lock) async {
    // One-off schedule for an exact moment, so UTC is used for the zone.
    final when = tz.TZDateTime.from(lock.lockUntil, tz.UTC);
    final details = _details(
      channelId: _endedChannelId,
      channelName: 'Lock ended',
    );

    Future<void> schedule(AndroidScheduleMode mode) => _plugin.zonedSchedule(
      id: _endedId(lock.id),
      title: 'Lock Ended',
      body: _endedBody(lock),
      scheduledDate: when,
      notificationDetails: details,
      androidScheduleMode: mode,
    );

    try {
      await schedule(AndroidScheduleMode.exactAllowWhileIdle);
    } on PlatformException {
      // Exact alarms not allowed on this device: fall back to the system's
      // flexible timing instead of dropping the notification.
      await schedule(AndroidScheduleMode.inexactAllowWhileIdle);
    }
  }

  Future<List<LockedAppModel>> _activeLocks() async {
    final box = await Hive.openBox('locked_apps_data');
    final now = DateTime.now();
    final result = <LockedAppModel>[];

    for (final key in box.keys) {
      final data = box.get(key);
      if (data == null) continue;
      final model = LockedAppModel.fromJson(Map<String, dynamic>.from(data));
      if (model.userId == LocalStorage.userId && model.lockUntil.isAfter(now)) {
        result.add(model);
      }
    }
    return result;
  }

  // ─── Texts ────────────────────────────────────────────────────────────────

  String _startedBody(List<LockedAppModel> locks) {
    final first = locks.first;

    // iOS: Flutter only knows how many apps were picked, not their names.
    if (first.iosAppCount != null) {
      final subject = first.iosAppCount == 1
          ? 'Your selected app is'
          : 'Your selected apps are';
      return '$subject locked for ${first.lockedDuration}';
    }

    if (locks.length == 1) {
      return '${first.name} is locked for ${first.lockedDuration}';
    }

    final sameDuration = locks.every(
          (l) => l.lockedDuration == first.lockedDuration,
    );
    return sameDuration
        ? '${locks.length} apps are locked for ${first.lockedDuration}'
        : '${locks.length} apps are locked';
  }

  String _endedBody(LockedAppModel lock) {
    if (lock.iosAppCount != null) {
      return lock.iosAppCount == 1
          ? 'Your app is available again'
          : 'Your apps are available again';
    }
    return '${lock.name} is available again';
  }

  // ─── Ids ──────────────────────────────────────────────────────────────────

  int _startedId() =>
      (DateTime.now().millisecondsSinceEpoch ~/ 1000) & 0x3fffffff;

  int _endedId(String lockId) => _endedFlag | _stableHash(lockId);

  bool _isEndedId(int id) => (id & _endedFlag) != 0;

  /// String.hashCode is not guaranteed to be the same between runs, so a small
  /// FNV-style hash is used to get the same id every time for the same lock.
  int _stableHash(String value) {
    var hash = 0x811c9dc5 & 0x3fffffff;
    for (final unit in value.codeUnits) {
      hash ^= unit;
      hash = (hash * 16777619) & 0x3fffffff;
    }
    return hash;
  }
}
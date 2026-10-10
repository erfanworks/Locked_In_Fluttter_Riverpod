import 'dart:async';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:locked_in/core/network/api_service.dart';
import 'package:locked_in/core/constants/api_endpoints.dart';
import 'package:locked_in/core/services/app_monitoring_service.dart';
import 'package:locked_in/core/services/lock_notification_service.dart';
import 'package:locked_in/core/services/shield_service.dart';
import 'package:locked_in/features/create_lock/data/models/app_to_lock_model.dart';
import 'package:locked_in/features/home/data/models/locked_app_model.dart';
import 'package:locked_in/core/network/local_storage.dart';

abstract class CreateLockLocalDataSource {
  Future<List<AppToLockModel>> getAvailableApps();
  Future<void> createLock(Map<String, int> appDurations);

  // iOS-only
  Future<bool> requestIosAuthorization();
  Future<({int apps, int categories})> pickIosApps();
  Future<void> createIosLock(int durationMinutes);
}

class CreateLockLocalDataSourceImpl implements CreateLockLocalDataSource {
  final AppMonitoringService _monitoringService = AppMonitoringService();
  final ShieldService _shieldService = ShieldService();
  int _iosPickedAppCount = 0;
  int _iosPickedCategoryCount = 0;

  @override
  Future<List<AppToLockModel>> getAvailableApps() async {
    final apps = await _monitoringService.getInstalledApps();

    return apps
        .where((app) => app['packageName'] != 'com.lockedinlimited.locked_in')
        .map(
          (app) => AppToLockModel(
            id: app['packageName'] ?? '',
            name: app['appName'] ?? '',
            category: 'Installed App',
            iconKey: app['packageName'] ?? '',
            iconBytes: app['appIcon'],
          ),
        )
        .toList();
  }

  @override
  Future<void> createLock(Map<String, int> appDurations) async {
    final box = await Hive.openBox('locked_apps_data');
    final apps = await getAvailableApps();

    final now = DateTime.now();
    final groupId = 'grp_${now.millisecondsSinceEpoch}';
    final createdLocks = <LockedAppModel>[];
    for (var entry in appDurations.entries) {
      final appId = entry.key;
      final durationInMinutes = entry.value;

      final lockUntil = now.add(Duration(minutes: durationInMinutes));

      final appInfo = apps.firstWhere((a) => a.id == appId);

      final lockedModel = LockedAppModel(
        id: appInfo.id,
        name: appInfo.name,
        category: appInfo.category,
        lockedDuration: _formatDuration(durationInMinutes),
        iconKey: appInfo.iconKey,
        lockUntil: lockUntil,
        iconBytes: appInfo.iconBytes,
        userId: LocalStorage.userId, // Set user ID
        groupId: groupId,
      );

      await box.put(appId, lockedModel.toJson());
      createdLocks.add(lockedModel);

      // Save to lock_sessions for focus duration calculation
      final sessionId = '${appId}_${now.millisecondsSinceEpoch}';
      final sessionData = {
        'id': sessionId,
        'appId': appId,
        'appName': appInfo.name,
        'startTime': now.toIso8601String(),
        'endTime': lockUntil.toIso8601String(),
        'userId': LocalStorage.userId,
      };
      final sessionsBox = await Hive.openBox('lock_sessions');
      await sessionsBox.put(sessionId, sessionData);

      // Update native side with timestamp
      await _monitoringService.updateAppLockUntil(
        appId,
        lockUntil.millisecondsSinceEpoch,
      );
    }

    // Also update the general blocked_apps list on native side (All active locks)
    final allBlockedAppIds = box.keys.map((k) => k.toString()).toList();
    await _monitoringService.updateBlockedApps(allBlockedAppIds);
    unawaited(LockNotificationService.instance.onLocksCreated(createdLocks));
  }

  @override
  Future<bool> requestIosAuthorization() {
    return _shieldService.requestAuthorization();
  }

  @override
  Future<({int apps, int categories})> pickIosApps() async {
    final result = await _shieldService.showAppPicker();
    _iosPickedAppCount = result.apps;
    _iosPickedCategoryCount = result.categories;
    return result;
  }

  @override
  Future<void> createIosLock(int durationMinutes) async {
    final box = await Hive.openBox('locked_apps_data');
    final now = DateTime.now();
    final lockUntil = now.add(Duration(minutes: durationMinutes));
    final sessionId = 'ios_${now.millisecondsSinceEpoch}';

    final label = _buildIosSelectionLabel(_iosPickedAppCount, _iosPickedCategoryCount);

    final lockedModel = LockedAppModel(
      id: sessionId,
      name: label,
      category: '',
      lockedDuration: _formatDuration(durationMinutes),
      iconKey: '',
      lockUntil: lockUntil,
      userId: LocalStorage.userId,
      iosAppCount: _iosPickedAppCount + _iosPickedCategoryCount,
    );

    await box.put(sessionId, lockedModel.toJson());
    final sessionsBox = await Hive.openBox('lock_sessions');
    await sessionsBox.put(sessionId, {
      'id': sessionId,
      'appId': sessionId,
      'appName': label,
      'startTime': now.toIso8601String(),
      'endTime': lockUntil.toIso8601String(),
      'userId': LocalStorage.userId,
    });
    await _shieldService.lockApps(durationMinutes);
    // Best-effort: backend schedules the silent push for unlock_time
    try {
      await ApiService.post(
        ApiEndpoints.lockApp,
        body: {
          'app_name': label,
          'app_id': sessionId,
          'unlock_time': lockUntil.toUtc().toIso8601String(),
        },
      );
    } catch (_) {}
    unawaited(LockNotificationService.instance.onLocksCreated([lockedModel]));
  }

  String _buildIosSelectionLabel(int apps, int categories) {
    final parts = <String>[];
    if (apps > 0) parts.add('$apps app${apps > 1 ? 's' : ''}');
    if (categories > 0) parts.add('$categories categor${categories > 1 ? 'ies' : 'y'}');
    return '${parts.join(', ')} locked';
  }

  String _formatDuration(int minutes) {
    final hours = minutes ~/ 60;
    final remainingMinutes = minutes % 60;
    if (hours == 0) return '$remainingMinutes min';
    if (remainingMinutes == 0) return '$hours hour${hours > 1 ? 's' : ''}';
    return '$hours h $remainingMinutes min';
  }
}

import 'package:flutter/services.dart';

class ShieldService {
  static const MethodChannel _channel = MethodChannel(
    'com.lockedinlimited.locked_in/shield',
  );

  Future<bool> requestAuthorization() async {
    try {
      final bool? result = await _channel.invokeMethod('requestAuthorization');
      return result ?? false;
    } on PlatformException catch (e) {
      print("Failed to request authorization: ${e.message}");
      return false;
    }
  }

  Future<bool> isAuthorized() async {
    try {
      final bool? result = await _channel.invokeMethod('isAuthorized');
      return result ?? false;
    } on PlatformException catch (e) {
      print("Failed to check authorization: ${e.message}");
      return false;
    }
  }

  /// Opens Apple's native app picker; returns number of apps/categories selected
  Future<int> showAppPicker() async {
    try {
      final int? result = await _channel.invokeMethod('showAppPicker');
      return result ?? 0;
    } on PlatformException catch (e) {
      print("Failed to show app picker: ${e.message}");
      return 0;
    }
  }

  Future<bool> lockApps(int durationMinutes) async {
    try {
      final bool? result = await _channel.invokeMethod('lockApps', {
        'durationMinutes': durationMinutes,
      });
      return result ?? false;
    } on PlatformException catch (e) {
      print("Failed to lock apps: ${e.message}");
      return false;
    }
  }

  Future<bool> unlockApps() async {
    try {
      final bool? result = await _channel.invokeMethod('unlockApps');
      return result ?? false;
    } on PlatformException catch (e) {
      print("Failed to unlock apps: ${e.message}");
      return false;
    }
  }
}
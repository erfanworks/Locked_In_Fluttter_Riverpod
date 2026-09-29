import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:locked_in/core/services/hive_service.dart';
import 'package:locked_in/core/services/injection.dart';

class PermissionIntroNotifier extends StateNotifier<bool> {
  final HiveService _hive;
  static const String _boxName = 'settings';
  static const String _key = 'permission_intro_done';

  PermissionIntroNotifier(this._hive) : super(false) {
    _load();
  }

  Future<void> _load() async {
    final done = await _hive.get<bool>(_boxName, _key) ?? false;
    if (mounted) state = done;
  }

  Future<void> complete() async {
    await _hive.put<bool>(_boxName, _key, true);
    state = true;
  }
}

final permissionIntroProvider =
    StateNotifierProvider<PermissionIntroNotifier, bool>(
      (ref) => PermissionIntroNotifier(getIt<HiveService>()),
    );

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:locked_in/features/create_lock/data/datasources/create_lock_local_data_source.dart';
import 'package:locked_in/features/create_lock/data/repositories/create_lock_repository_impl.dart';
import 'package:locked_in/features/create_lock/domain/entities/app_to_lock_entity.dart';
import 'package:locked_in/features/create_lock/domain/usecases/create_lock_usecase.dart';
import 'package:locked_in/features/create_lock/domain/usecases/get_available_apps_usecase.dart';
import 'package:locked_in/features/create_lock/domain/usecases/request_ios_authorization_usecase.dart';
import 'package:locked_in/features/create_lock/domain/usecases/pick_ios_apps_usecase.dart';
import 'package:locked_in/features/create_lock/domain/usecases/create_ios_lock_usecase.dart';
import 'package:locked_in/features/create_lock/presentation/providers/create_lock_state.dart';

class CreateLockNotifier extends StateNotifier<CreateLockState> {
  final GetAvailableAppsUseCase _getApps;
  final CreateLockUseCase _createLock;
  final RequestIosAuthorizationUseCase _requestIosAuth;
  final PickIosAppsUseCase _pickIosApps;
  final CreateIosLockUseCase _createIosLock;

  CreateLockNotifier({
    required GetAvailableAppsUseCase getApps,
    required CreateLockUseCase createLock,
    required RequestIosAuthorizationUseCase requestIosAuth,
    required PickIosAppsUseCase pickIosApps,
    required CreateIosLockUseCase createIosLock,
  }) : _getApps = getApps,
       _createLock = createLock,
       _requestIosAuth = requestIosAuth,
       _pickIosApps = pickIosApps,
       _createIosLock = createIosLock,
       super(const CreateLockState()) {
    loadApps();
  }

  Future<void> loadApps() async {
    state = state.copyWith(status: CreateLockStatus.loading);
    final result = await _getApps();
    result.fold(
      (f) => state = state.copyWith(
        status: CreateLockStatus.failure,
        errorMessage: f.message,
      ),
      (apps) => state = state.copyWith(
        status: CreateLockStatus.success,
        allApps: apps,
        filteredApps: apps,
      ),
    );
  }

  void search(String query) {
    final q = query.toLowerCase().trim();
    final filtered = q.isEmpty
        ? state.allApps
        : state.allApps
              .where(
                (a) =>
                    a.name.toLowerCase().contains(q) ||
                    a.category.toLowerCase().contains(q),
              )
              .toList();
    state = state.copyWith(searchQuery: query, filteredApps: filtered);
  }

  void toggleApp(AppToLockEntity app) {
    final updated = Set<String>.from(state.selectedAppIds);
    if (updated.contains(app.id)) {
      updated.remove(app.id);
    } else {
      updated.add(app.id);
    }
    state = state.copyWith(selectedAppIds: updated);
  }

  void setDuration(String appId, int durationIndex) {
    final updatedDurations = Map<String, int>.from(state.selectedAppDurations);
    updatedDurations[appId] = durationIndex;
    state = state.copyWith(selectedAppDurations: updatedDurations);
  }

  void resetStatus() {
    state = state.copyWith(status: CreateLockStatus.initial);
  }

  Future<void> confirmLock() async {
    if (!state.hasSelection) return;
    state = state.copyWith(status: CreateLockStatus.submitting);

    final selectedDurations = <String, int>{};
    for (var id in state.selectedAppIds) {
      selectedDurations[id] = state.selectedAppDurations[id] ?? 30;
    }

    final result = await _createLock(selectedDurations);
    result.fold(
      (f) => state = state.copyWith(
        status: CreateLockStatus.failure,
        errorMessage: f.message,
      ),
      (_) => state = state.copyWith(
        status: CreateLockStatus.success,
        selectedAppIds: {},
        selectedAppDurations: {},
      ),
    );
  }

  // ─── iOS-only ─────────────────────────────────────────────

  Future<bool> requestIosAuthorization() async {
    final result = await _requestIosAuth();
    return result.getOrElse((_) => false);
  }

  Future<void> pickIosApps() async {
    final result = await _pickIosApps();
    result.fold(
          (f) => state = state.copyWith(
        status: CreateLockStatus.failure,
        errorMessage: f.message,
      ),
          (selection) => state = state.copyWith(
        iosSelectedAppCount: selection.apps,
        iosSelectedCategoryCount: selection.categories,
      ),
    );
  }

  void setIosDuration(int minutes) {
    state = state.copyWith(iosDurationMinutes: minutes);
  }

  Future<void> confirmIosLock() async {
    if (!state.hasIosSelection) return;
    state = state.copyWith(status: CreateLockStatus.submitting);

    final result = await _createIosLock(state.iosDurationMinutes);
    result.fold(
      (f) => state = state.copyWith(
        status: CreateLockStatus.failure,
        errorMessage: f.message,
      ),
      (_) => state = state.copyWith(
        status: CreateLockStatus.success,
        iosSelectedAppCount: 0,
        iosSelectedCategoryCount: 0,
      ),
    );
  }
}

// ─── Providers ───────────────────────────────────────────────────────────────

final _createLockDataSourceProvider = Provider<CreateLockLocalDataSource>(
  (_) => CreateLockLocalDataSourceImpl(),
);

final _createLockRepositoryProvider = Provider(
  (ref) => CreateLockRepositoryImpl(ref.read(_createLockDataSourceProvider)),
);

final _getAvailableAppsProvider = Provider(
  (ref) => GetAvailableAppsUseCase(ref.read(_createLockRepositoryProvider)),
);

final _createLockUseCaseProvider = Provider(
  (ref) => CreateLockUseCase(ref.read(_createLockRepositoryProvider)),
);

final _requestIosAuthProvider = Provider(
  (ref) => RequestIosAuthorizationUseCase(ref.read(_createLockRepositoryProvider)),
);

final _pickIosAppsProvider = Provider(
  (ref) => PickIosAppsUseCase(ref.read(_createLockRepositoryProvider)),
);

final _createIosLockProvider = Provider(
  (ref) => CreateIosLockUseCase(ref.read(_createLockRepositoryProvider)),
);

final createLockProvider =
    StateNotifierProvider.autoDispose<CreateLockNotifier, CreateLockState>(
      (ref) => CreateLockNotifier(
        getApps: ref.read(_getAvailableAppsProvider),
        createLock: ref.read(_createLockUseCaseProvider),
        requestIosAuth: ref.read(_requestIosAuthProvider),
        pickIosApps: ref.read(_pickIosAppsProvider),
        createIosLock: ref.read(_createIosLockProvider),
      ),
    );

import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities/app_to_lock_entity.dart';
import '../../domain/repositories/create_lock_repository.dart';
import '../datasources/create_lock_local_data_source.dart';

class CreateLockRepositoryImpl implements CreateLockRepository {
  final CreateLockLocalDataSource _localDataSource;

  const CreateLockRepositoryImpl(this._localDataSource);

  @override
  Future<Either<Failure, List<AppToLockEntity>>> getAvailableApps() async {
    try {
      final result = await _localDataSource.getAvailableApps();
      return right(result);
    } catch (_) {
      return left(CacheFailure('Failed to load available apps'));
    }
  }

  @override
  Future<Either<Failure, void>> createLock(
      Map<String, int> appDurations,
      ) async {
    try {
      await _localDataSource.createLock(appDurations);
      return right(null);
    } catch (_) {
      return left(CacheFailure('Failed to create lock'));
    }
  }

  @override
  Future<Either<Failure, bool>> requestIosAuthorization() async {
    try {
      final result = await _localDataSource.requestIosAuthorization();
      return right(result);
    } catch (_) {
      return left(CacheFailure('Failed to request authorization'));
    }
  }

  @override
  Future<Either<Failure, ({int apps, int categories})>> pickIosApps() async {
    try {
      final result = await _localDataSource.pickIosApps();
      return right(result);
    } catch (_) {
      return left(CacheFailure('Failed to open app picker'));
    }
  }

  @override
  Future<Either<Failure, void>> createIosLock(int durationMinutes) async {
    try {
      await _localDataSource.createIosLock(durationMinutes);
      return right(null);
    } catch (_) {
      return left(CacheFailure('Failed to create lock'));
    }
  }
}
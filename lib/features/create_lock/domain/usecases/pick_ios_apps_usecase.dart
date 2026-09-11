import 'package:fpdart/fpdart.dart';
import 'package:locked_in/core/errors/failures.dart';
import 'package:locked_in/features/create_lock/domain/repositories/create_lock_repository.dart';

class PickIosAppsUseCase {
  final CreateLockRepository _repository;

  const PickIosAppsUseCase(this._repository);

  Future<Either<Failure, ({int apps, int categories})>> call() {
    return _repository.pickIosApps();
  }
}
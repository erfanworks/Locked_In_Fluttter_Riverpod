import 'package:fpdart/fpdart.dart';
import 'package:locked_in/core/errors/failures.dart';
import 'package:locked_in/features/create_lock/domain/repositories/create_lock_repository.dart';

class CreateIosLockUseCase {
  final CreateLockRepository _repository;

  const CreateIosLockUseCase(this._repository);

  Future<Either<Failure, void>> call(int durationMinutes) {
    return _repository.createIosLock(durationMinutes);
  }
}
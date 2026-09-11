import 'package:fpdart/fpdart.dart';
import 'package:locked_in/core/errors/failures.dart';
import 'package:locked_in/features/create_lock/domain/repositories/create_lock_repository.dart';

class RequestIosAuthorizationUseCase {
  final CreateLockRepository _repository;

  const RequestIosAuthorizationUseCase(this._repository);

  Future<Either<Failure, bool>> call() {
    return _repository.requestIosAuthorization();
  }
}
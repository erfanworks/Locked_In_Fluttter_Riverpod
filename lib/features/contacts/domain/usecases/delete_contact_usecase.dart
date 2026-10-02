import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:locked_in/core/errors/failures.dart';
import 'package:locked_in/features/contacts/domain/repositories/contact_repository.dart';

@injectable
class DeleteContactUseCase {
  final ContactRepository _repository;

  DeleteContactUseCase(this._repository);

  Future<Either<Failure, void>> call(String id) {
    return _repository.deleteContact(id);
  }
}
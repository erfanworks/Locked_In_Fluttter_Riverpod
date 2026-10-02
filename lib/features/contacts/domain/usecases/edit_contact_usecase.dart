import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:locked_in/core/errors/failures.dart';
import 'package:locked_in/features/contacts/domain/repositories/contact_repository.dart';

@injectable
class EditContactUseCase {
  final ContactRepository _repository;

  EditContactUseCase(this._repository);

  Future<Either<Failure, void>> call(EditContactParams params) {
    return _repository.editContact(
      id: params.id,
      name: params.name,
      email: params.email,
      contact: params.contact,
      relation: params.relation,
    );
  }
}

class EditContactParams {
  final String id;
  final String name;
  final String email;
  final String contact;
  final String relation;

  EditContactParams({
    required this.id,
    required this.name,
    required this.email,
    required this.contact,
    required this.relation,
  });
}
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:locked_in/core/services/injection.dart';
import 'package:locked_in/features/contacts/domain/entities/contact_entity.dart';
import 'package:locked_in/features/contacts/domain/usecases/edit_contact_usecase.dart';
import 'package:locked_in/features/contacts/presentation/providers/add_contact_provider.dart';
import 'package:locked_in/features/contacts/presentation/providers/contacts_provider.dart';

/// Same loading / error / success shape as the add-contact flow,
/// so [AddContactState] is reused.
class EditContactNotifier extends StateNotifier<AddContactState> {
  final EditContactUseCase _editContactUseCase;
  final Ref _ref;

  EditContactNotifier(this._editContactUseCase, this._ref)
      : super(AddContactState());

  Future<void> editContact({
    required ContactEntity original,
    required String name,
    required String email,
    required String relation,
  }) async {
    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      isSuccess: false,
    );

    final result = await _editContactUseCase(
      EditContactParams(
        id: original.id,
        name: name,
        email: email,
        // The form has no phone field, so the stored value is kept as it is.
        contact: original.contact,
        relation: relation,
      ),
    );

    result.fold(
          (failure) => state = state.copyWith(
        isLoading: false,
        errorMessage: failure.message,
      ),
          (_) {
        // The API returns no data on update, so apply the edited values locally.
        _ref
            .read(contactsProvider.notifier)
            .onContactUpdated(
          original.copyWith(name: name, email: email, relation: relation),
        );
        state = state.copyWith(isLoading: false, isSuccess: true);
      },
    );
  }
}

final editContactProvider =
StateNotifierProvider.autoDispose<EditContactNotifier, AddContactState>((
    ref,
    ) {
  return EditContactNotifier(getIt<EditContactUseCase>(), ref);
});
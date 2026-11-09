import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';
import 'package:locked_in/core/errors/failures.dart';
import 'package:locked_in/core/services/injection.dart';
import 'package:locked_in/features/auth/domain/repositories/auth_repository.dart';

class ForgotPasswordState {
  final String email;
  final String resetCode;
  final bool isLoading;

  const ForgotPasswordState({
    this.email = '',
    this.resetCode = '',
    this.isLoading = false,
  });

  ForgotPasswordState copyWith({
    String? email,
    String? resetCode,
    bool? isLoading,
  }) {
    return ForgotPasswordState(
      email: email ?? this.email,
      resetCode: resetCode ?? this.resetCode,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

/// Every action returns `null` on success, or an error message on failure.
class ForgotPasswordNotifier extends StateNotifier<ForgotPasswordState> {
  final AuthRepository _repo;

  ForgotPasswordNotifier(this._repo) : super(const ForgotPasswordState());

  static const _sessionExpired = 'Session expired. Please try again.';

  Future<String?> _run(
    Future<Either<Failure, dynamic>> Function() call,
  ) async {
    state = state.copyWith(isLoading: true);
    try {
      final result = await call();
      return result.fold((f) => f.message, (_) => null);
    } finally {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<String?> sendOtp(String email) {
    state = state.copyWith(email: email);
    return _run(() => _repo.forgotPassword(email));
  }

  Future<String?> verifyOtp(String code) async {
    if (state.email.isEmpty) return _sessionExpired;
    state = state.copyWith(isLoading: true);
    try {
      final result = await _repo.verifyForgotPasswordOtp(state.email, code);
      return result.fold((f) => f.message, (resetCode) {
        state = state.copyWith(resetCode: resetCode);
        return null;
      });
    } finally {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<String?> resendOtp() async {
    if (state.email.isEmpty) return _sessionExpired;
    return _run(() => _repo.resendOtp(state.email));
  }

  Future<String?> resetPassword(
    String newPassword,
    String confirmPassword,
  ) async {
    if (state.resetCode.isEmpty) return _sessionExpired;
    final code = state.resetCode;
    final error = await _run(
      () => _repo.resetPassword(code, newPassword, confirmPassword),
    );
    if (error == null) state = const ForgotPasswordState();
    return error;
  }
}

final forgotPasswordProvider =
    StateNotifierProvider<ForgotPasswordNotifier, ForgotPasswordState>((ref) {
  return ForgotPasswordNotifier(getIt<AuthRepository>());
});

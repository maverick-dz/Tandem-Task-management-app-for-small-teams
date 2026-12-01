import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/validation/field_validators.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/storage/storage_providers.dart';
import 'package:tandem/features/auth/data/auth_repository.dart';

/// What the sign-in screen shows (screens 004 and 043).
class SignInState {
  const SignInState({
    this.submitting = false,
    this.error,
    this.emailIssue,
    this.passwordIssue,
  });

  final bool submitting;

  /// The last failure of the repository, cleared when the next try starts.
  final ApiError? error;
  final FieldIssue? emailIssue;
  final FieldIssue? passwordIssue;

  /// Wrong email or password: shows the banner, keeps the email and clears the
  /// password.
  bool get invalidCredentials => error?.kind == ApiErrorKind.invalidCredentials;
}

/// Signs a person in through [AuthRepository] and records them in
/// [authStateProvider]. It never touches the network `sessionProvider`: the
/// prototype has no token (contract G.1, U-02).
class SignInController extends Notifier<SignInState> {
  int _epoch = 0;

  @override
  SignInState build() {
    _epoch++;
    return const SignInState();
  }

  /// Returns true when the person is signed in. A second call while one is
  /// running is ignored.
  Future<bool> submit({required String email, required String password}) async {
    if (state.submitting) return false;

    final emailIssue = validateEmail(email);
    // Sign-in only needs *a* password: the length rule belongs to sign-up.
    final passwordIssue = password.isEmpty ? FieldIssue.required : null;
    if (emailIssue != null || passwordIssue != null) {
      state = SignInState(emailIssue: emailIssue, passwordIssue: passwordIssue);
      return false;
    }

    final epoch = _epoch;
    state = const SignInState(submitting: true);
    try {
      final user = await ref
          .read(authRepositoryProvider)
          .signIn(email: email.trim(), password: password);
      if (!ref.mounted || epoch != _epoch) return false;
      ref.read(authStateProvider.notifier).signIn(user);
      await ref.read(settingsProvider.notifier).saveSignedInUser(user);
      state = const SignInState();
      return true;
    } on ApiError catch (error) {
      if (!ref.mounted || epoch != _epoch) return false;
      state = SignInState(error: error);
      return false;
    } on Object {
      if (!ref.mounted || epoch != _epoch) return false;
      state = const SignInState(error: ApiError(kind: ApiErrorKind.unknown));
      return false;
    }
  }

  /// Called when the person edits a field: the old message no longer applies.
  void clearMessages() {
    if (state.error == null &&
        state.emailIssue == null &&
        state.passwordIssue == null) {
      return;
    }
    state = SignInState(submitting: state.submitting);
  }
}

final signInControllerProvider =
    NotifierProvider.autoDispose<SignInController, SignInState>(
      SignInController.new,
    );

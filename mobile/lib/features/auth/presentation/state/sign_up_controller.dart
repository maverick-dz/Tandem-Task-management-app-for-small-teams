import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/validation/field_validators.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/storage/storage_providers.dart';
import 'package:tandem/features/auth/data/auth_repository.dart';

/// What the sign-up screen shows (screen 003).
class SignUpState {
  const SignUpState({
    this.submitting = false,
    this.error,
    this.nameIssue,
    this.emailIssue,
    this.passwordIssue,
    this.consentMissing = false,
  });

  final bool submitting;
  final ApiError? error;
  final FieldIssue? nameIssue;
  final FieldIssue? emailIssue;
  final FieldIssue? passwordIssue;

  /// The person has not ticked the consent box.
  final bool consentMissing;

  /// Shown on the email field itself, not in a banner.
  bool get emailTaken => error?.kind == ApiErrorKind.emailTaken;

  /// A failure that is not about one field: shown in a banner.
  bool get hasBannerError => error != null && !emailTaken;
}

/// Creates an in-memory account and signs the person in. Like sign-in it
/// writes [authStateProvider] only (contract G.1).
class SignUpController extends Notifier<SignUpState> {
  int _epoch = 0;

  @override
  SignUpState build() {
    _epoch++;
    return const SignUpState();
  }

  /// [consent] is the state of the checkbox. Returns true when the account was
  /// created and the person is signed in.
  Future<bool> submit({
    required String fullName,
    required String email,
    required String password,
    required bool consent,
  }) async {
    if (state.submitting) return false;

    final nameIssue = validateFullName(fullName);
    final emailIssue = validateEmail(email);
    final passwordIssue = validatePassword(password);
    if (nameIssue != null ||
        emailIssue != null ||
        passwordIssue != null ||
        !consent) {
      state = SignUpState(
        nameIssue: nameIssue,
        emailIssue: emailIssue,
        passwordIssue: passwordIssue,
        consentMissing: !consent,
      );
      return false;
    }

    final epoch = _epoch;
    state = const SignUpState(submitting: true);
    try {
      final user = await ref
          .read(authRepositoryProvider)
          .signUp(
            fullName: fullName.trim(),
            email: email.trim(),
            password: password,
          );
      if (!ref.mounted || epoch != _epoch) return false;
      ref.read(authStateProvider.notifier).signIn(user);
      await ref.read(settingsProvider.notifier).saveSignedInUser(user);
      state = const SignUpState();
      return true;
    } on ApiError catch (error) {
      if (!ref.mounted || epoch != _epoch) return false;
      state = SignUpState(error: error);
      return false;
    } on Object {
      if (!ref.mounted || epoch != _epoch) return false;
      state = const SignUpState(error: ApiError(kind: ApiErrorKind.unknown));
      return false;
    }
  }

  /// Called when the person edits a field.
  void clearMessages() {
    final s = state;
    if (s.error == null &&
        s.nameIssue == null &&
        s.emailIssue == null &&
        s.passwordIssue == null &&
        !s.consentMissing) {
      return;
    }
    state = SignUpState(submitting: s.submitting);
  }
}

final signUpControllerProvider =
    NotifierProvider.autoDispose<SignUpController, SignUpState>(
      SignUpController.new,
    );

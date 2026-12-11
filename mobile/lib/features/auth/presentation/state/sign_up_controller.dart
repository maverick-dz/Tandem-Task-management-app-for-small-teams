import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/validation/field_validators.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/storage/settings_cubit.dart';
import 'package:tandem/features/auth/data/auth_repository.dart';
import 'package:tandem/core/network/session.dart';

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
/// writes [AuthCubit] only (contract G.1).
class SignUpCubit extends Cubit<SignUpState> {
  SignUpCubit({
    required AuthRepository repository,
    required AuthCubit authCubit,
    required SettingsCubit settingsCubit,
    SessionCubit? sessionCubit,
  }) : _repository = repository,
       _authCubit = authCubit,
       _settingsCubit = settingsCubit,
       _sessionCubit = sessionCubit,
       super(const SignUpState());
  final SessionCubit? _sessionCubit;
  final AuthRepository _repository;
  final AuthCubit _authCubit;
  final SettingsCubit _settingsCubit;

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
      emit(
        SignUpState(
          nameIssue: nameIssue,
          emailIssue: emailIssue,
          passwordIssue: passwordIssue,
          consentMissing: !consent,
        ),
      );
      return false;
    }

    emit(const SignUpState(submitting: true));
    try {
      final user = await _repository.signUp(
        fullName: fullName.trim(),
        email: email.trim(),
        password: password,
      );
      if (isClosed) return false;
      _sessionCubit?.markSignedIn();
      _authCubit.signIn(user);
      await _settingsCubit.saveSignedInUser(user);
      if (isClosed) return false;
      emit(const SignUpState());
      return true;
    } on ApiError catch (error) {
      if (isClosed) return false;
      emit(SignUpState(error: error));
      return false;
    } on Object {
      if (isClosed) return false;
      emit(const SignUpState(error: ApiError(kind: ApiErrorKind.unknown)));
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
    emit(SignUpState(submitting: s.submitting));
  }
}

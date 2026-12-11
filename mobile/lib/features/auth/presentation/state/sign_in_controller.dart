import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/validation/field_validators.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/storage/settings_cubit.dart';
import 'package:tandem/features/auth/data/auth_repository.dart';
import 'package:tandem/core/network/session.dart';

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
/// [AuthCubit]. It never touches the network [SessionCubit]: the
/// prototype has no token (contract G.1, U-02).
class SignInCubit extends Cubit<SignInState> {
  SignInCubit({
    required AuthRepository repository,
    required AuthCubit authCubit,
    required SettingsCubit settingsCubit,
    SessionCubit? sessionCubit,
  }) : _repository = repository,
       _authCubit = authCubit,
       _settingsCubit = settingsCubit,
       _sessionCubit = sessionCubit,
       super(const SignInState());

  final SessionCubit? _sessionCubit;
  final AuthRepository _repository;
  final AuthCubit _authCubit;
  final SettingsCubit _settingsCubit;

  /// Returns true when the person is signed in. A second call while one is
  /// running is ignored.
  Future<bool> submit({required String email, required String password}) async {
    if (state.submitting) return false;

    final emailIssue = validateEmail(email);
    // Sign-in only needs *a* password: the length rule belongs to sign-up.
    final passwordIssue = password.isEmpty ? FieldIssue.required : null;
    if (emailIssue != null || passwordIssue != null) {
      emit(SignInState(emailIssue: emailIssue, passwordIssue: passwordIssue));
      return false;
    }

    emit(const SignInState(submitting: true));
    try {
      final user = await _repository.signIn(
        email: email.trim(),
        password: password,
      );
      if (isClosed) return false;
      _sessionCubit?.markSignedIn();
      _authCubit.signIn(user);
      await _settingsCubit.saveSignedInUser(user);
      if (isClosed) return false;
      emit(const SignInState());
      return true;
    } on ApiError catch (error) {
      if (isClosed) return false;
      emit(SignInState(error: error));
      return false;
    } on Object {
      if (isClosed) return false;
      emit(const SignInState(error: ApiError(kind: ApiErrorKind.unknown)));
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
    emit(SignInState(submitting: state.submitting));
  }
}

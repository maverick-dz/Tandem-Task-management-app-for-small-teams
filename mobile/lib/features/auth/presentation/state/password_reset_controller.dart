import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/validation/field_validators.dart';
import 'package:tandem/core/mock/mock_errors.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/features/auth/data/auth_repository.dart';
import 'package:tandem/features/auth/data/models/reset_status.dart';

const Object _keep = Object();

/// One simulated password reset, across its three screens: reset password
/// (016), check your email (017) and choose a new password (042).
class PasswordResetState {
  const PasswordResetState({
    this.email = '',
    this.submitting = false,
    this.error,
    this.emailIssue,
    this.passwordIssue,
    this.confirmIssue,
    this.status,
  });

  /// The address of the request, shown on "Check your email".
  final String email;
  final bool submitting;
  final ApiError? error;
  final FieldIssue? emailIssue;
  final FieldIssue? passwordIssue;
  final FieldIssue? confirmIssue;

  /// Null until [PasswordResetController.loadStatus] has answered.
  final ResetStatus? status;

  bool get statusKnown => status != null;

  /// The link can still be used.
  bool get linkUsable => status == ResetStatus.pending;

  PasswordResetState copyWith({
    String? email,
    bool? submitting,
    Object? error = _keep,
    Object? emailIssue = _keep,
    Object? passwordIssue = _keep,
    Object? confirmIssue = _keep,
    Object? status = _keep,
  }) {
    return PasswordResetState(
      email: email ?? this.email,
      submitting: submitting ?? this.submitting,
      error: identical(error, _keep) ? this.error : error as ApiError?,
      emailIssue: identical(emailIssue, _keep)
          ? this.emailIssue
          : emailIssue as FieldIssue?,
      passwordIssue: identical(passwordIssue, _keep)
          ? this.passwordIssue
          : passwordIssue as FieldIssue?,
      confirmIssue: identical(confirmIssue, _keep)
          ? this.confirmIssue
          : confirmIssue as FieldIssue?,
      status: identical(status, _keep) ? this.status : status as ResetStatus?,
    );
  }
}

/// Drives the simulated reset (contract D.4). Nothing is sent: the screens say
/// so. It starts again from nothing whenever the signed-in account changes.
class PasswordResetController extends Notifier<PasswordResetState> {
  int _epoch = 0;

  @override
  PasswordResetState build() {
    ref.watch(authStateProvider.select((s) => s.user?.id));
    _epoch++;
    return const PasswordResetState();
  }

  bool _stale(int epoch) => !ref.mounted || epoch != _epoch;

  /// Starts (or restarts) the request for [email]. Returns true when the
  /// person should move on to "Check your email". The result is the same
  /// whether or not the address belongs to an account.
  Future<bool> request(String email) async {
    if (state.submitting) return false;

    final issue = validateEmail(email);
    if (issue != null) {
      state = state.copyWith(emailIssue: issue, error: null);
      return false;
    }

    final epoch = _epoch;
    state = state.copyWith(
      submitting: true,
      error: null,
      emailIssue: null,
      status: null,
    );
    try {
      await ref.read(authRepositoryProvider).requestPasswordReset(email.trim());
      if (_stale(epoch)) return false;
      state = state.copyWith(email: email.trim(), submitting: false);
      return true;
    } on ApiError catch (error) {
      if (_stale(epoch)) return false;
      state = state.copyWith(submitting: false, error: error);
      return false;
    } on Object {
      if (_stale(epoch)) return false;
      state = state.copyWith(
        submitting: false,
        error: const ApiError(kind: ApiErrorKind.unknown),
      );
      return false;
    }
  }

  /// "Send the link again" on "Check your email".
  Future<bool> resend() => request(state.email);

  /// Reads where the current request stands. Never fails.
  Future<void> loadStatus() async {
    final epoch = _epoch;
    final status = await ref.read(authRepositoryProvider).resetStatus();
    if (_stale(epoch)) return;
    state = state.copyWith(status: status);
  }

  /// Saves the new password. Returns true on success.
  ///
  /// A link that is no longer usable switches the screen to its "not valid"
  /// state instead of showing a field error.
  Future<bool> complete({
    required String password,
    required String confirmation,
  }) async {
    if (state.submitting) return false;

    final passwordIssue = validatePassword(password);
    final confirmIssue = passwordIssue == null
        ? validatePasswordConfirmation(password, confirmation)
        : null;
    if (passwordIssue != null || confirmIssue != null) {
      state = state.copyWith(
        passwordIssue: passwordIssue,
        confirmIssue: confirmIssue,
        error: null,
      );
      return false;
    }

    final epoch = _epoch;
    state = state.copyWith(
      submitting: true,
      error: null,
      passwordIssue: null,
      confirmIssue: null,
    );
    try {
      await ref.read(authRepositoryProvider).completePasswordReset(password);
      if (_stale(epoch)) return false;
      state = state.copyWith(submitting: false, status: ResetStatus.used);
      return true;
    } on ApiError catch (error) {
      if (_stale(epoch)) return false;
      if (error.code == codeResetLinkInvalid) {
        // Re-read the real status so "expired" and "used" stay accurate.
        final status = await ref.read(authRepositoryProvider).resetStatus();
        if (_stale(epoch)) return false;
        state = state.copyWith(
          submitting: false,
          status: status == ResetStatus.pending ? ResetStatus.none : status,
        );
      } else {
        state = state.copyWith(submitting: false, error: error);
      }
      return false;
    } on Object {
      if (_stale(epoch)) return false;
      state = state.copyWith(
        submitting: false,
        error: const ApiError(kind: ApiErrorKind.unknown),
      );
      return false;
    }
  }

  /// Called when the person edits a field.
  void clearMessages() {
    final s = state;
    if (s.error == null &&
        s.emailIssue == null &&
        s.passwordIssue == null &&
        s.confirmIssue == null) {
      return;
    }
    state = s.copyWith(
      error: null,
      emailIssue: null,
      passwordIssue: null,
      confirmIssue: null,
    );
  }

  /// Forgets the whole request ("Back to sign in").
  Future<void> reset() async {
    _epoch++;
    await ref.read(authRepositoryProvider).signOut();
    if (!ref.mounted) return;
    state = const PasswordResetState();
  }
}

final passwordResetControllerProvider =
    NotifierProvider<PasswordResetController, PasswordResetState>(
      PasswordResetController.new,
    );

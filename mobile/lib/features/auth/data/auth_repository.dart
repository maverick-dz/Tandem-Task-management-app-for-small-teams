import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tandem/core/mock/mock_providers.dart';
import 'package:tandem/core/network/current_user.dart';
import 'package:tandem/features/auth/data/mock_auth_repository.dart';
import 'package:tandem/features/auth/data/models/reset_status.dart';

/// Everything the sign-in, sign-up and reset screens need. Every failure is an
/// `ApiError`.
///
/// There is no token anywhere. A real implementation (built on `dioProvider`
/// and `guardApi`) replaces [authRepositoryProvider] later and the screens do
/// not change.
abstract interface class AuthRepository {
  /// Throws `invalidCredentials` for a wrong password and for an unknown email
  /// alike, and a network error when the call fails.
  Future<CurrentUser> signIn({required String email, required String password});

  /// Creates an account. Throws `emailTaken` when the email exists (in any
  /// letter case) and `validation` for a bad name, email or password.
  Future<CurrentUser> signUp({
    required String fullName,
    required String email,
    required String password,
  });

  /// Forgets any pending simulated reset. Never fails.
  Future<void> signOut();

  /// Starts a simulated reset. The result is the same whether or not the email
  /// belongs to an account. Throws `validation` for a badly formed email.
  Future<void> requestPasswordReset(String email);

  /// The status of the current simulated request.
  Future<ResetStatus> resetStatus();

  /// Sets the new password. Throws `RESET_LINK_INVALID` unless the request is
  /// pending, and `validation` for a short password.
  Future<void> completePasswordReset(String newPassword);
}

/// The prototype uses the in-memory mock.
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => MockAuthRepository(
    store: ref.watch(mockStoreProvider),
    controls: ref.watch(mockControlsProvider),
  ),
);

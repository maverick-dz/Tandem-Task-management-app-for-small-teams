import 'package:tandem/core/config/app_config.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/core/network/current_user.dart';
import 'package:tandem/features/auth/data/cached_auth_repository.dart';
import 'package:tandem/features/auth/data/mock_auth_repository.dart';
import 'package:tandem/features/auth/data/models/reset_status.dart';

/// Everything the sign-in, sign-up and reset screens need. Every failure is an
/// `ApiError`.
abstract interface class AuthRepository {
  static AuthRepository? _instance;

  /// Returns the singleton [AuthRepository] based on [AppConfig.useMockAuth].
  static AuthRepository getInstance() => _instance ??= AppConfig.useMockAuth
      ? MockAuthRepository(
          store: MockStore.shared(),
          controls: MockControls.fromEnvironment(),
        )
      : AuthCachedRepo();

  /// Replaces the singleton for tests.
  static void setInstance(AuthRepository instance) {
    _instance = instance;
  }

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
  Future<ResetStatus> resetStatus({String? token});

  /// Sets the new password. Throws `RESET_LINK_INVALID` unless the request is
  /// pending, and `validation` for a short password.
  Future<void> completePasswordReset(String newPassword, {String? token});

  /// Erases the account on the server and everything cached for it. Throws
  /// `lastAdmin` (409, `detail.team_ids`) or `memberHasOpenTasks` (409).
  Future<void> deleteAccount();

  /// Throws `invalidCredentials` (400) when [currentPassword] is wrong.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });
}

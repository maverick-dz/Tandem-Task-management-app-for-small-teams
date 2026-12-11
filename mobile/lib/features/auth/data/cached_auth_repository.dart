import 'package:tandem/core/config/app_config.dart';
import 'package:tandem/core/data/dto/user_dto.dart';
import 'package:tandem/core/database/local_database.dart';
import 'package:tandem/core/database/tables/profile_local_table.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/core/network/current_user.dart';
import 'package:tandem/features/auth/data/api_auth_repository.dart';
import 'package:tandem/features/auth/data/auth_repository.dart';
import 'package:tandem/features/auth/data/mock_auth_repository.dart';
import 'package:tandem/features/auth/data/models/reset_status.dart';

/// Cached [AuthRepository] composing [AuthApiRepo] and local SQLite cleanup.
class AuthCachedRepo implements AuthRepository {
  AuthCachedRepo({
    AuthApiRepo? api,
    MockAuthRepository? mockReset,
    ProfileLocalTable? profileTable,
    LocalDatabase? database,
  }) : _api = api ?? AuthApiRepo(),
       _mockReset =
           mockReset ??
           MockAuthRepository(
             store: MockStore.shared(),
             controls: MockControls.fromEnvironment(),
           ),
       _profileTable = profileTable ?? ProfileLocalTable.getInstance(),
       _database = database ?? LocalDatabase.getInstance();

  final AuthApiRepo _api;
  final MockAuthRepository _mockReset;
  final ProfileLocalTable _profileTable;
  final LocalDatabase _database;

  String? _lastAccountId;

  @override
  Future<CurrentUser> signIn({
    required String email,
    required String password,
  }) async {
    final user = await _api.signIn(email: email, password: password);
    await _onSignedIn(user);
    return user;
  }

  @override
  Future<void> deleteAccount() async {
    await _api.deleteAccount();
    _lastAccountId = null;
    await _database.clearAllAccountData();
  }

  @override
  Future<CurrentUser> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final user = await _api.signUp(
      fullName: fullName,
      email: email,
      password: password,
    );
    await _onSignedIn(user);
    return user;
  }

  Future<void> _onSignedIn(CurrentUser user) async {
    await _database.clearAccountDataExcept(user.id);
    _lastAccountId = user.id;
    await _profileTable.insert(
      ProfileLocalRecord(
        accountId: user.id,
        user: UserDto(
          id: user.id,
          fullName: user.fullName,
          email: user.email,
          language: user.language,
          consentPolicyVersion: user.consentVersion,
        ),
      ),
    );
  }

  @override
  Future<void> signOut() async {
    await _api.signOut();
    _lastAccountId = null;
    await _database.clearAllAccountData();
  }

  @override
  Future<void> requestPasswordReset(String email) =>
      AppConfig.useMockPasswordReset
      ? _mockReset.requestPasswordReset(email)
      : _api.requestPasswordReset(email);

  @override
  Future<ResetStatus> resetStatus({String? token}) =>
      AppConfig.useMockPasswordReset
      ? _mockReset.resetStatus(token: token)
      : _api.resetStatus(token: token);

  @override
  Future<void> completePasswordReset(String newPassword, {String? token}) =>
      AppConfig.useMockPasswordReset
      ? _mockReset.completePasswordReset(newPassword, token: token)
      : _api.completePasswordReset(newPassword, token: token);

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) => _api.changePassword(
    currentPassword: currentPassword,
    newPassword: newPassword,
  );
}

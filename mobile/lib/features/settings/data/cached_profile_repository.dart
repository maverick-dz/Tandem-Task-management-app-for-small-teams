import 'package:tandem/core/data/dto/user_dto.dart';
import 'package:tandem/core/database/tables/profile_local_table.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/network/current_user.dart';
import 'package:tandem/features/settings/data/api_profile_repository.dart';
import 'package:tandem/features/settings/data/profile_repository.dart';

/// Read-through cached [ProfileRepository] composing [ProfileApiRepo] and
/// `profile_local`.
class ProfileCachedRepo implements ProfileRepository {
  ProfileCachedRepo({
    ProfileApiRepo? api,
    ProfileLocalTable? profileTable,
  }) : _api = api ?? ProfileApiRepo(),
       _profileTable = profileTable ?? ProfileLocalTable.getInstance();

  final ProfileApiRepo _api;
  final ProfileLocalTable _profileTable;

  String? _lastAccountId;

  Future<void> _saveUser(CurrentUser user) async {
    _lastAccountId = user.id;
    await _profileTable.replaceAll(
      accountId: user.id,
      items: <ProfileLocalRecord>[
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
      ],
    );
  }

  @override
  Future<CurrentUser> getMe() async {
    try {
      final user = await _api.getMe();
      await _saveUser(user);
      return user;
    } on ApiError catch (error) {
      if (!error.isNetwork) rethrow;
      final accountId = _lastAccountId;
      if (accountId != null) {
        final cached = await _profileTable.getById(accountId);
        if (cached != null) return cached.user.toDomain();
      }
      final all = await _profileTable.getRecords();
      if (all.isNotEmpty) return all.first.user.toDomain();
      rethrow;
    }
  }

  @override
  Future<CurrentUser> updateProfile({String? fullName, String? email}) async {
    final user = await _api.updateProfile(fullName: fullName, email: email);
    await _saveUser(user);
    return user;
  }

  @override
  Future<void> setLanguage(String code) => _api.setLanguage(code);

  @override
  Future<void> recordConsent(String policyVersion) =>
      _api.recordConsent(policyVersion);

  @override
  Future<String> policyVersion() => _api.policyVersion();

  @override
  Future<void> registerDeviceToken({
    required String token,
    required String platform,
  }) => _api.registerDeviceToken(token: token, platform: platform);

  @override
  Future<void> unregisterDeviceToken({required String token}) =>
      _api.unregisterDeviceToken(token: token);
}

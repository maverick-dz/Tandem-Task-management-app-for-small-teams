import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/mock_errors.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/core/network/current_user.dart';
import 'package:tandem/features/settings/data/profile_repository.dart';

/// In-memory [ProfileRepository] backed by [MockStore].
class ProfileMockRepo implements ProfileRepository {
  ProfileMockRepo({required this.store, required this.controls});

  final MockStore store;
  final MockControls controls;

  String _language = 'device';
  String? _consentVersion;

  @override
  Future<CurrentUser> getMe() async {
    await controls.simulate();
    final u = store.findUserByEmail('amina@tandem.example');
    if (u == null) throw mockNotFound();
    return CurrentUser(
      id: u.id,
      email: u.email,
      fullName: u.fullName,
      language: _language,
      consentVersion: _consentVersion,
    );
  }

  @override
  Future<CurrentUser> updateProfile({String? fullName, String? email}) async {
    await controls.simulate();
    final u = store.findUserByEmail('amina@tandem.example');
    if (u == null) throw mockNotFound();
    return CurrentUser(
      id: u.id,
      email: email?.trim() ?? u.email,
      fullName: fullName?.trim() ?? u.fullName,
      language: _language,
      consentVersion: _consentVersion,
    );
  }

  @override
  Future<void> setLanguage(String code) async {
    await controls.simulate();
    _language = code;
  }

  @override
  Future<void> recordConsent(String policyVersion) async {
    await controls.simulate();
    _consentVersion = policyVersion;
  }

  @override
  Future<String> policyVersion() async {
    await controls.simulate();
    return '1.0';
  }

  @override
  Future<void> registerDeviceToken({
    required String token,
    required String platform,
  }) => controls.simulate();

  @override
  Future<void> unregisterDeviceToken({required String token}) =>
      controls.simulate();
}

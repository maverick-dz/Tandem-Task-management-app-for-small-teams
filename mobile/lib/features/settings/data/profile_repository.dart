import 'package:tandem/core/config/app_config.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/core/network/current_user.dart';
import 'package:tandem/features/settings/data/cached_profile_repository.dart';
import 'package:tandem/features/settings/data/mock_profile_repository.dart';

/// Profile, language, consent and device-token contract.
abstract interface class ProfileRepository {
  static ProfileRepository? _instance;

  /// Returns the singleton [ProfileRepository] based on
  /// [AppConfig.useMockProfile].
  static ProfileRepository getInstance() =>
      _instance ??= AppConfig.useMockProfile
      ? ProfileMockRepo(
          store: MockStore.shared(),
          controls: MockControls.fromEnvironment(),
        )
      : ProfileCachedRepo();

  /// Replaces the singleton for tests.
  static void setInstance(ProfileRepository instance) {
    _instance = instance;
  }

  /// Fetches the signed-in person (`GET /users/me`).
  Future<CurrentUser> getMe();

  /// Edit profile (screen 057). Only the fields given are changed.
  Future<CurrentUser> updateProfile({String? fullName, String? email});

  /// Also the language of push messages (`PUT /users/me/language`).
  Future<void> setLanguage(String code);

  /// Idempotent on the server, so it is safe to call after every sign in.
  Future<void> recordConsent(String policyVersion);

  /// Current privacy policy version (`GET /users/policy-version`).
  Future<String> policyVersion();

  /// Registers a push token (`PUT /notifications/device-tokens`).
  Future<void> registerDeviceToken({
    required String token,
    required String platform,
  });

  /// Unregisters a push token (`DELETE /notifications/device-tokens`).
  Future<void> unregisterDeviceToken({required String token});
}

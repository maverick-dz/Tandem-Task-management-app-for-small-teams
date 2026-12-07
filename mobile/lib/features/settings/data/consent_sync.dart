import 'package:tandem/core/storage/app_settings.dart';
import 'package:tandem/features/settings/data/profile_repository.dart';

/// The privacy consent is given before an account exists (screen 054), so it is
/// kept on the phone first. Call [syncAfterSignIn] right after sign in or sign
/// up (R's screens) to record it on the server. Safe to call every time.
class ConsentSync {
  ConsentSync({
    required AppSettings Function() readSettings,
    required ProfileRepository profileRepository,
  }) : _readSettings = readSettings,
       _profileRepository = profileRepository;

  final AppSettings Function() _readSettings;
  final ProfileRepository _profileRepository;

  Future<void> syncAfterSignIn() async {
    if (!_readSettings().privacyConsent) return;
    final version = await _profileRepository.policyVersion();
    await _profileRepository.recordConsent(version);
  }
}

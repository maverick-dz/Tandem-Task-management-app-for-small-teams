import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tandem/core/domain/enums/reminder_offset.dart';
import 'package:tandem/core/network/current_user.dart';
import 'package:tandem/core/storage/app_settings.dart';
import 'package:tandem/core/storage/settings_store.dart';

/// Preferences of the device. Every change is saved straight away.
class SettingsCubit extends Cubit<AppSettings> {
  SettingsCubit({
    required SettingsStore store,
    AppSettings initial = const AppSettings(),
  }) : _store = store,
       super(initial);

  final SettingsStore _store;

  Future<void> _update(AppSettings next) {
    emit(next);
    return _store.save(next);
  }

  Future<void> selectLanguage(String code) =>
      _update(state.copyWith(languageCode: code, followPhoneLanguage: false));

  Future<void> setFollowPhoneLanguage({required bool value}) =>
      _update(state.copyWith(followPhoneLanguage: value));

  Future<void> markOnboardingSeen() =>
      _update(state.copyWith(onboardingSeen: true));

  Future<void> acceptPrivacy() => _update(state.copyWith(privacyConsent: true));

  Future<void> markReminderPromptSeen() =>
      _update(state.copyWith(reminderPromptSeen: true));

  Future<void> setNotifyAssignedToMe({required bool value}) =>
      _update(state.copyWith(notifyAssignedToMe: value));

  Future<void> setNotifyBeforeDeadline({required bool value}) =>
      _update(state.copyWith(notifyBeforeDeadline: value));

  Future<void> setNotifyOverdue({required bool value}) =>
      _update(state.copyWith(notifyOverdue: value));

  Future<void> setDefaultReminder(ReminderOffset offset) =>
      _update(state.copyWith(defaultReminder: offset));

  Future<void> saveSignedInUser(CurrentUser user) => _updateBestEffort(
    state.copyWith(
      signedInUserId: user.id,
      signedInEmail: user.email,
      signedInFullName: user.fullName,
    ),
  );

  Future<void> clearSignedInUser() =>
      _updateBestEffort(state.copyWith(clearSignedInUser: true));

  Future<void> _updateBestEffort(AppSettings next) async {
    emit(next);
    try {
      await _store.save(next);
    } on Object {
      // Bare unit tests without SharedPreferences still keep in-memory state.
    }
  }
}

import 'package:shared_preferences/shared_preferences.dart';
import 'package:tandem/core/domain/enums/reminder_offset.dart';
import 'package:tandem/core/storage/app_settings.dart';

abstract interface class SettingsStore {
  Future<AppSettings> load();

  Future<void> save(AppSettings settings);
}

class SharedPreferencesSettingsStore implements SettingsStore {
  static const String _language = 'settings.language';
  static const String _followPhone = 'settings.followPhoneLanguage';
  static const String _onboarding = 'settings.onboardingSeen';
  static const String _consent = 'settings.privacyConsent';
  static const String _reminders = 'settings.reminderPromptSeen';
  static const String _notifyAssigned = 'settings.notifyAssignedToMe';
  static const String _notifyDeadline = 'settings.notifyBeforeDeadline';
  static const String _notifyOverdue = 'settings.notifyOverdue';
  static const String _defaultReminder = 'settings.defaultReminder';
  static const String _signedInUserId = 'settings.signedInUserId';
  static const String _signedInEmail = 'settings.signedInEmail';
  static const String _signedInFullName = 'settings.signedInFullName';

  @override
  Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    return AppSettings(
      languageCode: prefs.getString(_language),
      followPhoneLanguage: prefs.getBool(_followPhone) ?? true,
      onboardingSeen: prefs.getBool(_onboarding) ?? false,
      privacyConsent: prefs.getBool(_consent) ?? false,
      reminderPromptSeen: prefs.getBool(_reminders) ?? false,
      notifyAssignedToMe: prefs.getBool(_notifyAssigned) ?? true,
      notifyBeforeDeadline: prefs.getBool(_notifyDeadline) ?? true,
      notifyOverdue: prefs.getBool(_notifyOverdue) ?? true,
      defaultReminder:
          ReminderOffset.tryFromApi(prefs.getString(_defaultReminder)) ??
          ReminderOffset.oneDayBefore,
      signedInUserId: prefs.getString(_signedInUserId),
      signedInEmail: prefs.getString(_signedInEmail),
      signedInFullName: prefs.getString(_signedInFullName),
    );
  }

  @override
  Future<void> save(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    final language = settings.languageCode;
    if (language == null) {
      await prefs.remove(_language);
    } else {
      await prefs.setString(_language, language);
    }
    await prefs.setBool(_followPhone, settings.followPhoneLanguage);
    await prefs.setBool(_onboarding, settings.onboardingSeen);
    await prefs.setBool(_consent, settings.privacyConsent);
    await prefs.setBool(_reminders, settings.reminderPromptSeen);
    await prefs.setBool(_notifyAssigned, settings.notifyAssignedToMe);
    await prefs.setBool(_notifyDeadline, settings.notifyBeforeDeadline);
    await prefs.setBool(_notifyOverdue, settings.notifyOverdue);
    await prefs.setString(_defaultReminder, settings.defaultReminder.apiValue);
    await _writeOptional(prefs, _signedInUserId, settings.signedInUserId);
    await _writeOptional(prefs, _signedInEmail, settings.signedInEmail);
    await _writeOptional(prefs, _signedInFullName, settings.signedInFullName);
  }

  static Future<void> _writeOptional(
    SharedPreferences prefs,
    String key,
    String? value,
  ) => value == null ? prefs.remove(key) : prefs.setString(key, value);
}

class InMemorySettingsStore implements SettingsStore {
  InMemorySettingsStore([this.settings = const AppSettings()]);

  AppSettings settings;
  int saveCount = 0;

  @override
  Future<AppSettings> load() async => settings;

  @override
  Future<void> save(AppSettings settings) async {
    this.settings = settings;
    saveCount++;
  }
}

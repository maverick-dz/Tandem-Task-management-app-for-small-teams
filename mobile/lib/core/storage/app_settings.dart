import 'package:tandem/core/domain/enums/reminder_offset.dart';

/// Preferences kept on the device (not on the server).
class AppSettings {
  const AppSettings({
    this.languageCode,
    this.followPhoneLanguage = true,
    this.onboardingSeen = false,
    this.privacyConsent = false,
    this.reminderPromptSeen = false,
    this.notifyAssignedToMe = true,
    this.notifyBeforeDeadline = true,
    this.notifyOverdue = true,
    this.defaultReminder = ReminderOffset.oneDayBefore,
    this.signedInUserId,
    this.signedInEmail,
    this.signedInFullName,
  });

  /// `ar`, `fr` or `en`; null until the person picks one.
  final String? languageCode;

  /// When true the app language follows the phone setting (spec F9).
  final bool followPhoneLanguage;
  final bool onboardingSeen;
  final bool privacyConsent;
  final bool reminderPromptSeen;
  final bool notifyAssignedToMe;
  final bool notifyBeforeDeadline;
  final bool notifyOverdue;
  final ReminderOffset defaultReminder;
  final String? signedInUserId;
  final String? signedInEmail;
  final String? signedInFullName;

  /// The language to force, or null to follow the phone.
  String? get forcedLanguageCode => followPhoneLanguage ? null : languageCode;

  AppSettings copyWith({
    String? languageCode,
    bool? followPhoneLanguage,
    bool? onboardingSeen,
    bool? privacyConsent,
    bool? reminderPromptSeen,
    bool? notifyAssignedToMe,
    bool? notifyBeforeDeadline,
    bool? notifyOverdue,
    ReminderOffset? defaultReminder,
    String? signedInUserId,
    String? signedInEmail,
    String? signedInFullName,
    bool clearSignedInUser = false,
  }) {
    return AppSettings(
      languageCode: languageCode ?? this.languageCode,
      followPhoneLanguage: followPhoneLanguage ?? this.followPhoneLanguage,
      onboardingSeen: onboardingSeen ?? this.onboardingSeen,
      privacyConsent: privacyConsent ?? this.privacyConsent,
      reminderPromptSeen: reminderPromptSeen ?? this.reminderPromptSeen,
      notifyAssignedToMe: notifyAssignedToMe ?? this.notifyAssignedToMe,
      notifyBeforeDeadline: notifyBeforeDeadline ?? this.notifyBeforeDeadline,
      notifyOverdue: notifyOverdue ?? this.notifyOverdue,
      defaultReminder: defaultReminder ?? this.defaultReminder,
      signedInUserId: clearSignedInUser
          ? null
          : (signedInUserId ?? this.signedInUserId),
      signedInEmail: clearSignedInUser
          ? null
          : (signedInEmail ?? this.signedInEmail),
      signedInFullName: clearSignedInUser
          ? null
          : (signedInFullName ?? this.signedInFullName),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.languageCode == languageCode &&
      other.followPhoneLanguage == followPhoneLanguage &&
      other.onboardingSeen == onboardingSeen &&
      other.privacyConsent == privacyConsent &&
      other.reminderPromptSeen == reminderPromptSeen &&
      other.notifyAssignedToMe == notifyAssignedToMe &&
      other.notifyBeforeDeadline == notifyBeforeDeadline &&
      other.notifyOverdue == notifyOverdue &&
      other.defaultReminder == defaultReminder &&
      other.signedInUserId == signedInUserId &&
      other.signedInEmail == signedInEmail &&
      other.signedInFullName == signedInFullName;

  @override
  int get hashCode => Object.hash(
    languageCode,
    followPhoneLanguage,
    onboardingSeen,
    privacyConsent,
    reminderPromptSeen,
    notifyAssignedToMe,
    notifyBeforeDeadline,
    notifyOverdue,
    defaultReminder,
    signedInUserId,
    signedInEmail,
    signedInFullName,
  );
}

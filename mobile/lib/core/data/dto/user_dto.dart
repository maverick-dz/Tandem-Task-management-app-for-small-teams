import 'package:tandem/core/data/dto/dto_parsers.dart';
import 'package:tandem/core/domain/enums/reminder_offset.dart';
import 'package:tandem/core/network/current_user.dart';
import 'package:tandem/core/storage/app_language.dart';

/// DTO mirroring the Neon `users` row and the API `UserOut` payload.
///
/// `password_hash` exists on the server only and is never represented here.
class UserDto {
  const UserDto({
    required this.id,
    required this.fullName,
    required this.email,
    this.language = 'device',
    this.timezone = 'Africa/Algiers',
    this.notifyAssigned = true,
    this.notifyReminders = true,
    this.notifyOverdue = true,
    this.defaultReminder = ReminderOffset.oneDayBefore,
    this.emailVerifiedAt,
    this.createdAt,
    this.updatedAt,
    this.deletedAt,
    this.consentPolicyVersion,
    this.consentAcceptedAt,
  });

  factory UserDto.fromJson(Map<String, dynamic> json) {
    final consent = json['consent'];
    final consentMap = consent is Map<String, dynamic> ? consent : null;
    return UserDto(
      id: (json['id'] as String?) ?? '',
      fullName: (json['full_name'] as String?)?.trim() ?? '',
      email: (json['email'] as String?) ?? '',
      language: normalizeLanguage(json['language']),
      timezone: (json['timezone'] as String?) ?? 'Africa/Algiers',
      notifyAssigned: json['notify_assigned'] as bool? ?? true,
      notifyReminders: json['notify_reminders'] as bool? ?? true,
      notifyOverdue: json['notify_overdue'] as bool? ?? true,
      defaultReminder: parseReminderOffset(json['default_reminder']),
      emailVerifiedAt: tryParseUtcDateTime(json['email_verified_at']),
      createdAt: tryParseUtcDateTime(json['created_at']),
      updatedAt: tryParseUtcDateTime(json['updated_at']),
      deletedAt: tryParseUtcDateTime(json['deleted_at']),
      consentPolicyVersion: consentMap != null
          ? consentMap['policy_version'] as String?
          : json['consent_policy_version'] as String?,
      consentAcceptedAt: consentMap != null
          ? tryParseUtcDateTime(consentMap['accepted_at'])
          : tryParseUtcDateTime(json['consent_accepted_at']),
    );
  }

  final String id;
  final String fullName;
  final String email;
  final String language;
  final String timezone;
  final bool notifyAssigned;
  final bool notifyReminders;
  final bool notifyOverdue;
  final ReminderOffset defaultReminder;
  final DateTime? emailVerifiedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? deletedAt;
  final String? consentPolicyVersion;
  final DateTime? consentAcceptedAt;

  /// True when `language == 'device'` (follow the phone's language).
  bool get followPhoneLanguage => language == 'device';

  /// Resolved [AppLanguage], or null when following the phone's language.
  AppLanguage? get appLanguage =>
      followPhoneLanguage ? null : AppLanguage.fromCode(language);

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'full_name': fullName,
    'email': email,
    'language': language,
    'timezone': timezone,
    'notify_assigned': notifyAssigned,
    'notify_reminders': notifyReminders,
    'notify_overdue': notifyOverdue,
    'default_reminder': defaultReminder.apiValue,
    'email_verified_at': emailVerifiedAt == null
        ? null
        : toUtcIso8601(emailVerifiedAt!),
    'created_at': createdAt == null ? null : toUtcIso8601(createdAt!),
    'updated_at': updatedAt == null ? null : toUtcIso8601(updatedAt!),
    'deleted_at': deletedAt == null ? null : toUtcIso8601(deletedAt!),
    if (consentPolicyVersion != null)
      'consent': <String, dynamic>{
        'policy_version': consentPolicyVersion,
        if (consentAcceptedAt != null)
          'accepted_at': toUtcIso8601(consentAcceptedAt!),
      },
  };

  CurrentUser toDomain() => CurrentUser(
    id: id,
    email: email,
    fullName: fullName,
    language: language,
    consentVersion: consentPolicyVersion,
  );
}

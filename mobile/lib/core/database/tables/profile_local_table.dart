import 'package:tandem/core/data/dto/dto_parsers.dart';
import 'package:tandem/core/data/dto/user_dto.dart';
import 'package:tandem/core/database/db_base_table.dart';

class ProfileLocalRecord {
  const ProfileLocalRecord({
    required this.accountId,
    required this.user,
  });

  final String accountId;
  final UserDto user;
}

class ProfileLocalTable extends DBBaseTable<ProfileLocalRecord> {
  ProfileLocalTable([super.database]);

  static ProfileLocalTable? _instance;

  static ProfileLocalTable getInstance() => _instance ??= ProfileLocalTable();

  static void setInstance(ProfileLocalTable instance) {
    _instance = instance;
  }

  @override
  String get tableName => 'profile_local';

  @override
  String get primaryKeyColumn => 'account_id';

  @override
  ProfileLocalRecord fromMap(Map<String, Object?> map) => ProfileLocalRecord(
    accountId: map['account_id']! as String,
    user: UserDto(
      id: map['id']! as String,
      fullName: map['full_name']! as String,
      email: map['email']! as String,
      language: normalizeLanguage(map['language']),
      timezone: (map['timezone'] as String?) ?? 'Africa/Algiers',
      notifyAssigned: (map['notify_assigned'] as num?)?.toInt() != 0,
      notifyReminders: (map['notify_reminders'] as num?)?.toInt() != 0,
      notifyOverdue: (map['notify_overdue'] as num?)?.toInt() != 0,
      defaultReminder: parseReminderOffset(map['default_reminder']),
      emailVerifiedAt: tryParseUtcDateTime(map['email_verified_at']),
      createdAt: tryParseUtcDateTime(map['created_at']),
      updatedAt: tryParseUtcDateTime(map['updated_at']),
      deletedAt: tryParseUtcDateTime(map['deleted_at']),
      consentPolicyVersion: map['consent_policy_version'] as String?,
      consentAcceptedAt: tryParseUtcDateTime(map['consent_accepted_at']),
    ),
  );

  @override
  Map<String, Object?> toMap(ProfileLocalRecord item) {
    final u = item.user;
    return <String, Object?>{
      'account_id': item.accountId,
      'id': u.id,
      'full_name': u.fullName,
      'email': u.email,
      'language': u.language,
      'timezone': u.timezone,
      'notify_assigned': u.notifyAssigned ? 1 : 0,
      'notify_reminders': u.notifyReminders ? 1 : 0,
      'notify_overdue': u.notifyOverdue ? 1 : 0,
      'default_reminder': u.defaultReminder.apiValue,
      'email_verified_at': u.emailVerifiedAt == null
          ? null
          : toUtcIso8601(u.emailVerifiedAt!),
      'created_at': u.createdAt == null ? null : toUtcIso8601(u.createdAt!),
      'updated_at': u.updatedAt == null ? null : toUtcIso8601(u.updatedAt!),
      'deleted_at': u.deletedAt == null ? null : toUtcIso8601(u.deletedAt!),
      'consent_policy_version': u.consentPolicyVersion,
      'consent_accepted_at': u.consentAcceptedAt == null
          ? null
          : toUtcIso8601(u.consentAcceptedAt!),
    };
  }
}

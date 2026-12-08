import 'package:tandem/core/domain/enums/notification_type.dart';
import 'package:tandem/core/domain/enums/reminder_offset.dart';
import 'package:tandem/core/domain/enums/task_status.dart';
import 'package:tandem/core/domain/enums/team_purpose.dart';
import 'package:tandem/core/permissions/role.dart';

/// Epoch UTC fallback when a required timestamp is missing or malformed.
final DateTime epochUtc = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);

/// Parses an ISO-8601 string into a UTC [DateTime], or returns [fallback].
DateTime parseUtcDateTime(Object? value, {DateTime? fallback}) {
  final parsed = tryParseUtcDateTime(value);
  return parsed ?? fallback ?? epochUtc;
}

/// Parses an ISO-8601 string into a UTC [DateTime], or returns null.
DateTime? tryParseUtcDateTime(Object? value) {
  if (value is DateTime) return value.toUtc();
  if (value is! String || value.trim().isEmpty) return null;
  return DateTime.tryParse(value.trim())?.toUtc();
}

/// Formats [value] as a UTC ISO-8601 string.
String toUtcIso8601(DateTime value) => value.toUtc().toIso8601String();

/// Reads a string from [json] using [primaryKey] first, then [fallbackKey].
String? readString(
  Map<String, dynamic> json,
  String primaryKey, [
  String? fallbackKey,
]) {
  final primary = json[primaryKey];
  if (primary is String) return primary;
  if (fallbackKey != null) {
    final fallback = json[fallbackKey];
    if (fallback is String) return fallback;
  }
  return null;
}

/// Defensive parser for [TaskStatus], defaulting to [TaskStatus.todo].
TaskStatus parseTaskStatus(Object? value) {
  if (value is String) {
    for (final status in TaskStatus.values) {
      if (status.apiValue == value) return status;
    }
  }
  return TaskStatus.todo;
}

/// Defensive parser for [ReminderOffset], defaulting to
/// [ReminderOffset.defaultValue].
ReminderOffset parseReminderOffset(Object? value) {
  if (value is String) {
    return ReminderOffset.tryFromApi(value) ?? ReminderOffset.defaultValue;
  }
  return ReminderOffset.defaultValue;
}

/// Defensive parser for [TeamPurpose], defaulting to [TeamPurpose.defaultValue].
TeamPurpose parseTeamPurpose(Object? value) {
  if (value is String) {
    return TeamPurpose.tryFromApi(value) ?? TeamPurpose.defaultValue;
  }
  return TeamPurpose.defaultValue;
}

/// Defensive parser for [Role], defaulting to [Role.member].
Role parseRole(Object? value) {
  if (value is String) {
    return Role.tryFromApi(value) ?? Role.member;
  }
  return Role.member;
}

/// Defensive parser for [NotificationType].
///
/// Accepts both API enum strings (`task_assigned`, `task_reminder`,
/// `task_overdue`, `task_completed`) and Neon `notification_type` strings
/// (`assigned`, `due_soon`, `overdue`, `task_done`).
NotificationType parseNotificationType(Object? value) {
  if (value is String) {
    final direct = NotificationType.tryFromApi(value);
    if (direct != null) return direct;
    switch (value) {
      case 'assigned':
        return NotificationType.taskAssigned;
      case 'due_soon':
        return NotificationType.taskReminder;
      case 'overdue':
        return NotificationType.taskOverdue;
      case 'task_done':
        return NotificationType.taskCompleted;
    }
  }
  return NotificationType.taskAssigned;
}

/// Normalizes a user language string, mapping unknown or null to `'device'`.
String normalizeLanguage(Object? value) {
  if (value is String) {
    final trimmed = value.trim().toLowerCase();
    if (trimmed == 'ar' ||
        trimmed == 'fr' ||
        trimmed == 'en' ||
        trimmed == 'device') {
      return trimmed;
    }
  }
  return 'device';
}

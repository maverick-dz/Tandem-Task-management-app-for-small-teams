import 'package:tandem/core/domain/enums/notification_type.dart';
import 'package:tandem/core/domain/models/alert_view_model.dart';
import 'package:tandem/l10n/app_localizations.dart';

/// One sentence for an alert. It names the person who did it and the team,
/// and never a task title. A missing actor reads "Someone" and a missing team
/// reads "your team".
String alertSentence(AppLocalizations l10n, AlertView alert) {
  final actor = _nonEmpty(alert.actorName) ?? l10n.notifications_alertsSomeone;
  final team =
      _nonEmpty(alert.teamName) ?? l10n.notifications_alertsUnknownTeam;
  return switch (alert.type) {
    NotificationType.taskAssigned => l10n.notifications_alertsTaskAssigned(
      actor,
      team,
    ),
    NotificationType.taskReminder => l10n.notifications_alertsTaskReminder(
      team,
    ),
    NotificationType.taskOverdue => l10n.notifications_alertsTaskOverdue(team),
    NotificationType.taskCompleted => l10n.notifications_alertsTaskCompleted(
      actor,
      team,
    ),
    NotificationType.memberJoined => l10n.notifications_alertsMemberJoined(
      actor,
      team,
    ),
    NotificationType.weeklySummary => l10n.notifications_alertsWeeklySummary(
      team,
    ),
  };
}

/// "5 minutes ago", "1 day ago" and so on, built from the plural keys.
/// Under a minute (and any time in the future) is "Just now".
String relativeTime(AppLocalizations l10n, DateTime time, DateTime now) {
  final diff = now.difference(time);
  if (diff.inMinutes < 1) return l10n.notifications_alertsJustNow;
  if (diff.inHours < 1) {
    return l10n.notifications_alertsMinutesAgo(diff.inMinutes);
  }
  if (diff.inDays < 1) return l10n.notifications_alertsHoursAgo(diff.inHours);
  return l10n.notifications_alertsDaysAgo(diff.inDays);
}

/// The first letter of a name, for the avatar. Works for Arabic and emoji
/// (it takes the first code point, not the first UTF-16 unit).
String alertInitial(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) return '?';
  return String.fromCharCode(trimmed.runes.first).toUpperCase();
}

String? _nonEmpty(String? value) {
  if (value == null || value.trim().isEmpty) return null;
  return value;
}

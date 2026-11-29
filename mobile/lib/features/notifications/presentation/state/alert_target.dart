import 'package:tandem/core/domain/enums/notification_type.dart';
import 'package:tandem/core/domain/models/alert_view_model.dart';
import 'package:tandem/core/router/route_names.dart';

/// Where tapping [alert] leads, or null when it leads nowhere (the alert is
/// only marked as read).
///
/// Only routes that exist today are used (contract U-08):
/// - `member_joined` opens Team and roles of that alert's team, but only
///   while the person is still in that team ([teamIds]). Otherwise they stay
///   on the alerts: that team screen would only show them an error.
/// - `task_*` types need N's task detail and `weekly_summary` needs N's
///   progress. Neither route has a name yet, so they do not navigate. When N
///   adds them, this is the only place to change (a task alert also needs a
///   non-null task id).
String? alertTarget(AlertView alert, Set<String> teamIds) {
  switch (alert.type) {
    case NotificationType.memberJoined:
      final teamId = alert.teamId;
      if (teamId == null || !teamIds.contains(teamId)) return null;
      return RouteNames.teamMembers(teamId);
    case NotificationType.taskAssigned:
    case NotificationType.taskReminder:
    case NotificationType.taskOverdue:
    case NotificationType.taskCompleted:
    case NotificationType.weeklySummary:
      return null;
  }
}

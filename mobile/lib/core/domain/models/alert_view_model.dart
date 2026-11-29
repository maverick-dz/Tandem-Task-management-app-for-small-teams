import 'package:tandem/core/domain/enums/notification_type.dart';

/// One alert of the signed-in person: a Neon `notifications` row joined with
/// the team name and the actor name.
///
/// There is no task title: a notification row does not carry one. Team, task
/// and actor can be missing (`ON DELETE SET NULL` for the actor), and the
/// screen must cope with each.
class AlertView {
  const AlertView({
    required this.id,
    required this.type,
    required this.createdAt,
    this.readAt,
    this.teamId,
    this.teamName,
    this.taskId,
    this.actorName,
  });

  final String id;
  final NotificationType type;
  final DateTime createdAt;

  /// Null while the alert is unread.
  final DateTime? readAt;

  final String? teamId;
  final String? teamName;
  final String? taskId;

  /// Null when there is no actor, for example a weekly summary or a person
  /// whose account is gone. Show "Someone".
  final String? actorName;

  bool get isRead => readAt != null;

  @override
  bool operator ==(Object other) =>
      other is AlertView &&
      other.id == id &&
      other.type == type &&
      other.createdAt == createdAt &&
      other.readAt == readAt &&
      other.teamId == teamId &&
      other.teamName == teamName &&
      other.taskId == taskId &&
      other.actorName == actorName;

  @override
  int get hashCode => Object.hash(
    id,
    type,
    createdAt,
    readAt,
    teamId,
    teamName,
    taskId,
    actorName,
  );
}

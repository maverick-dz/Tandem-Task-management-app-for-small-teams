import 'package:tandem/core/domain/enums/notification_type.dart';

/// A row of the Neon `notifications` table.
class NotificationRecord {
  NotificationRecord({
    required this.id,
    required this.userId,
    required this.type,
    required this.createdAt,
    this.teamId,
    this.taskId,
    this.actorId,
    this.readAt,
  });

  final String id;
  final String userId;
  final String? teamId;
  final String? taskId;
  final String? actorId;
  final NotificationType type;
  DateTime? readAt;
  final DateTime createdAt;
}

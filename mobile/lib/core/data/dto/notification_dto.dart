import 'package:tandem/core/data/dto/dto_parsers.dart';
import 'package:tandem/core/domain/enums/notification_type.dart';
import 'package:tandem/core/domain/models/alert_view_model.dart';

/// DTO mirroring the Neon `notifications` row and the API `AlertOut` payload.
class NotificationDto {
  const NotificationDto({
    required this.id,
    required this.type,
    required this.createdAt,
    this.userId,
    this.teamId,
    this.teamName,
    this.taskId,
    this.actorId,
    this.actorName,
    this.readAt,
  });

  factory NotificationDto.fromJson(Map<String, dynamic> json) =>
      NotificationDto(
        id: (json['id'] as String?) ?? '',
        userId: json['user_id'] as String?,
        teamId: json['team_id'] as String?,
        teamName: json['team_name'] as String?,
        taskId: json['task_id'] as String?,
        actorId: json['actor_id'] as String?,
        actorName: json['actor_name'] as String?,
        type: parseNotificationType(json['type']),
        readAt: tryParseUtcDateTime(json['read_at']),
        createdAt: parseUtcDateTime(json['created_at']),
      );

  final String id;
  final String? userId;
  final String? teamId;
  final String? teamName;
  final String? taskId;
  final String? actorId;
  final String? actorName;
  final NotificationType type;
  final DateTime? readAt;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    if (userId != null) 'user_id': userId,
    'team_id': teamId,
    if (teamName != null) 'team_name': teamName,
    'task_id': taskId,
    if (actorId != null) 'actor_id': actorId,
    'actor_name': actorName,
    'type': type.apiValue,
    'read_at': readAt == null ? null : toUtcIso8601(readAt!),
    'created_at': toUtcIso8601(createdAt),
  };

  AlertView toDomain() => AlertView(
    id: id,
    type: type,
    createdAt: createdAt,
    readAt: readAt,
    teamId: teamId,
    teamName: teamName,
    taskId: taskId,
    actorName: actorName,
  );
}

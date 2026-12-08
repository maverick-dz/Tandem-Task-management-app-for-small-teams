import 'package:tandem/core/data/dto/dto_parsers.dart';
import 'package:tandem/core/domain/enums/task_status.dart';

/// DTO mirroring the Neon `task_assignees` row.
class TaskAssigneeDto {
  const TaskAssigneeDto({
    required this.taskId,
    required this.userId,
    required this.status,
    this.completedAt,
  });

  factory TaskAssigneeDto.fromJson(Map<String, dynamic> json) =>
      TaskAssigneeDto(
        taskId: (json['task_id'] as String?) ?? '',
        userId: (json['user_id'] as String?) ?? '',
        status: parseTaskStatus(json['status']),
        completedAt: tryParseUtcDateTime(json['completed_at']),
      );

  final String taskId;
  final String userId;
  final TaskStatus status;
  final DateTime? completedAt;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'task_id': taskId,
    'user_id': userId,
    'status': status.apiValue,
    'completed_at': completedAt == null ? null : toUtcIso8601(completedAt!),
  };
}

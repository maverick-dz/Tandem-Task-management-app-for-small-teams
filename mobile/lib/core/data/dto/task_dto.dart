import 'package:tandem/core/data/dto/dto_parsers.dart';
import 'package:tandem/core/domain/enums/reminder_offset.dart';
import 'package:tandem/core/domain/enums/task_status.dart';
import 'package:tandem/core/domain/models/task_view_model.dart';

/// DTO mirroring the Neon `tasks` row and the API `TaskOut` payload.
///
/// Reads API keys first (`assignee_id`, `created_by_id`, `reminder_offset`) and
/// falls back to Neon column names (`owner_id`, `created_by`, `reminder`).
/// Server-only fields (`recurrence_id`, `reminder_sent_at`,
/// `overdue_notified_at`) are ignored.
class TaskDto {
  const TaskDto({
    required this.id,
    required this.teamId,
    required this.title,
    required this.notes,
    required this.assigneeId,
    required this.assigneeName,
    required this.createdById,
    required this.createdByName,
    required this.status,
    required this.deadline,
    required this.reminderOffset,
    required this.version,
    required this.createdAt,
    this.completedAt,
    this.updatedAt,
    this.deletedAt,
    this.isOverdue,
    this.dueTomorrow,
  });

  factory TaskDto.fromJson(Map<String, dynamic> json) => TaskDto(
    id: (json['id'] as String?) ?? '',
    teamId: (json['team_id'] as String?) ?? '',
    title: (json['title'] as String?)?.trim() ?? '',
    notes: (json['notes'] as String?) ?? '',
    assigneeId: readString(json, 'assignee_id', 'owner_id') ?? '',
    assigneeName: (json['assignee_name'] as String?) ?? '',
    createdById: readString(json, 'created_by_id', 'created_by') ?? '',
    createdByName: (json['created_by_name'] as String?) ?? '',
    status: parseTaskStatus(json['status']),
    deadline: parseUtcDateTime(json['deadline']),
    reminderOffset: parseReminderOffset(
      json['reminder_offset'] ?? json['reminder'],
    ),
    completedAt: tryParseUtcDateTime(json['completed_at']),
    version: (json['version'] as num?)?.toInt() ?? 1,
    createdAt: parseUtcDateTime(json['created_at']),
    updatedAt: tryParseUtcDateTime(json['updated_at']),
    deletedAt: tryParseUtcDateTime(json['deleted_at']),
    isOverdue: json['is_overdue'] as bool?,
    dueTomorrow: json['due_tomorrow'] as bool?,
  );

  final String id;
  final String teamId;
  final String title;
  final String notes;
  final String assigneeId;
  final String assigneeName;
  final String createdById;
  final String createdByName;
  final TaskStatus status;
  final DateTime deadline;
  final ReminderOffset reminderOffset;
  final DateTime? completedAt;
  final int version;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? deletedAt;
  final bool? isOverdue;
  final bool? dueTomorrow;

  bool get isDeleted => deletedAt != null;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'team_id': teamId,
    'title': title,
    'notes': notes,
    'assignee_id': assigneeId.isEmpty ? null : assigneeId,
    'assignee_name': assigneeName.isEmpty ? null : assigneeName,
    'created_by_id': createdById.isEmpty ? null : createdById,
    'created_by_name': createdByName.isEmpty ? null : createdByName,
    'status': status.apiValue,
    'deadline': toUtcIso8601(deadline),
    'reminder_offset': reminderOffset.apiValue,
    'completed_at': completedAt == null ? null : toUtcIso8601(completedAt!),
    'version': version,
    'created_at': toUtcIso8601(createdAt),
    if (updatedAt != null) 'updated_at': toUtcIso8601(updatedAt!),
    if (deletedAt != null) 'deleted_at': toUtcIso8601(deletedAt!),
    if (isOverdue != null) 'is_overdue': isOverdue,
    if (dueTomorrow != null) 'due_tomorrow': dueTomorrow,
  };

  TaskView toDomain({DateTime? now}) {
    final reference = (now ?? DateTime.now()).toLocal();
    final today = DateTime(reference.year, reference.month, reference.day);
    final tomorrow = today.add(const Duration(days: 1));
    final localDeadline = deadline.toLocal();
    final dueDay = DateTime(
      localDeadline.year,
      localDeadline.month,
      localDeadline.day,
    );
    final isDone = status == TaskStatus.done;
    final computedOverdue = !isDone && localDeadline.isBefore(reference);
    final computedDueTomorrow =
        !isDone && !computedOverdue && dueDay == tomorrow;

    return TaskView(
      id: id,
      teamId: teamId,
      title: title,
      notes: notes,
      assigneeId: assigneeId,
      assigneeName: assigneeName,
      createdById: createdById,
      createdByName: createdByName,
      deadline: deadline,
      reminderOffset: reminderOffset,
      status: status,
      createdAt: createdAt,
      completedAt: completedAt,
      isOverdue: isOverdue ?? computedOverdue,
      dueTomorrow: dueTomorrow ?? computedDueTomorrow,
      version: version,
    );
  }
}

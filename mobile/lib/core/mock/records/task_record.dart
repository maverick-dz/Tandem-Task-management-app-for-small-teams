import 'package:tandem/core/domain/enums/reminder_offset.dart';
import 'package:tandem/core/domain/enums/task_status.dart';

/// A row of the Neon `tasks` table, as the mock store keeps it.
class TaskRecord {
  TaskRecord({
    required this.id,
    required this.teamId,
    required this.title,
    required this.assigneeId,
    required this.createdById,
    required this.deadline,
    required this.createdAt,
    required this.updatedAt,
    this.notes = '',
    this.reminderOffset = ReminderOffset.defaultValue,
    this.status = TaskStatus.todo,
    this.completedAt,
    this.version = 1,
    this.deletedAt,
  });

  final String id;
  final String teamId;
  String title;
  String notes;
  String assigneeId;
  final String createdById;
  DateTime deadline;
  ReminderOffset reminderOffset;
  TaskStatus status;
  final DateTime createdAt;
  DateTime updatedAt;
  DateTime? completedAt;
  int version;
  DateTime? deletedAt;

  bool get isLive => deletedAt == null;
}

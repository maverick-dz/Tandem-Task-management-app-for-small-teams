import 'package:tandem/core/domain/enums/reminder_offset.dart';
import 'package:tandem/core/domain/enums/task_status.dart';

/// A task as screens see it, with owner and creator names joined and deadline
/// flags computed against the current time.
class TaskView {
  const TaskView({
    required this.id,
    required this.teamId,
    required this.title,
    required this.notes,
    required this.assigneeId,
    required this.assigneeName,
    required this.createdById,
    required this.createdByName,
    required this.deadline,
    required this.reminderOffset,
    required this.status,
    required this.createdAt,
    required this.isOverdue,
    required this.dueTomorrow,
    required this.version,
    this.completedAt,
  });

  final String id;
  final String teamId;
  final String title;
  final String notes;
  final String assigneeId;
  final String assigneeName;
  final String createdById;
  final String createdByName;
  final DateTime deadline;
  final ReminderOffset reminderOffset;
  final TaskStatus status;
  final DateTime createdAt;
  final DateTime? completedAt;

  /// True when the task is not done and its deadline has passed.
  final bool isOverdue;

  /// True when the task is not done and falls on tomorrow's local date.
  final bool dueTomorrow;

  final int version;

  bool get isDone => status == TaskStatus.done;

  @override
  bool operator ==(Object other) =>
      other is TaskView &&
      other.id == id &&
      other.teamId == teamId &&
      other.title == title &&
      other.notes == notes &&
      other.assigneeId == assigneeId &&
      other.assigneeName == assigneeName &&
      other.createdById == createdById &&
      other.createdByName == createdByName &&
      other.deadline == deadline &&
      other.reminderOffset == reminderOffset &&
      other.status == status &&
      other.createdAt == createdAt &&
      other.completedAt == completedAt &&
      other.isOverdue == isOverdue &&
      other.dueTomorrow == dueTomorrow &&
      other.version == version;

  @override
  int get hashCode => Object.hash(
    id,
    teamId,
    title,
    notes,
    assigneeId,
    assigneeName,
    createdById,
    createdByName,
    deadline,
    reminderOffset,
    status,
    createdAt,
    completedAt,
    isOverdue,
    dueTomorrow,
    version,
  );
}

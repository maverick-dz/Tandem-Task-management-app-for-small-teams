import 'package:tandem/core/data/dto/dto_parsers.dart';
import 'package:tandem/core/database/db_base_table.dart';
import 'package:tandem/core/domain/enums/reminder_offset.dart';
import 'package:tandem/core/domain/enums/task_status.dart';
import 'package:tandem/core/domain/models/task_view_model.dart';

class TaskLocalRecord {
  const TaskLocalRecord({
    required this.accountId,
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
    required this.reminder,
    required this.version,
    required this.createdAt,
    required this.updatedAt,
    this.completedAt,
  });

  factory TaskLocalRecord.fromDomain(
    String accountId,
    TaskView view, {
    DateTime? updatedAt,
  }) {
    return TaskLocalRecord(
      accountId: accountId,
      id: view.id,
      teamId: view.teamId,
      title: view.title,
      notes: view.notes,
      assigneeId: view.assigneeId,
      assigneeName: view.assigneeName,
      createdById: view.createdById,
      createdByName: view.createdByName,
      status: view.status,
      deadline: view.deadline.toUtc(),
      reminder: view.reminderOffset,
      completedAt: view.completedAt?.toUtc(),
      version: view.version,
      createdAt: view.createdAt.toUtc(),
      updatedAt: (updatedAt ?? view.createdAt).toUtc(),
    );
  }

  final String accountId;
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
  final ReminderOffset reminder;
  final DateTime? completedAt;
  final int version;
  final DateTime createdAt;
  final DateTime updatedAt;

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
    final isOverdue = !isDone && localDeadline.isBefore(reference);
    final dueTomorrow = !isDone && !isOverdue && dueDay == tomorrow;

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
      reminderOffset: reminder,
      status: status,
      createdAt: createdAt,
      completedAt: completedAt,
      isOverdue: isOverdue,
      dueTomorrow: dueTomorrow,
      version: version,
    );
  }
}

class TasksLocalTable extends DBBaseTable<TaskLocalRecord> {
  TasksLocalTable([super.database]);

  static TasksLocalTable? _instance;

  static TasksLocalTable getInstance() => _instance ??= TasksLocalTable();

  static void setInstance(TasksLocalTable instance) {
    _instance = instance;
  }

  @override
  String get tableName => 'tasks_local';

  @override
  TaskLocalRecord fromMap(Map<String, Object?> map) => TaskLocalRecord(
    accountId: map['account_id']! as String,
    id: map['id']! as String,
    teamId: map['team_id']! as String,
    title: map['title']! as String,
    notes: map['notes']! as String,
    assigneeId: map['assignee_id']! as String,
    assigneeName: map['assignee_name']! as String,
    createdById: map['created_by_id']! as String,
    createdByName: map['created_by_name']! as String,
    status: parseTaskStatus(map['status']),
    deadline: parseUtcDateTime(map['deadline']),
    reminder: parseReminderOffset(map['reminder']),
    completedAt: tryParseUtcDateTime(map['completed_at']),
    version: (map['version']! as num).toInt(),
    createdAt: parseUtcDateTime(map['created_at']),
    updatedAt: parseUtcDateTime(map['updated_at']),
  );

  @override
  Map<String, Object?> toMap(TaskLocalRecord item) => <String, Object?>{
    'account_id': item.accountId,
    'id': item.id,
    'team_id': item.teamId,
    'title': item.title,
    'notes': item.notes,
    'assignee_id': item.assigneeId,
    'assignee_name': item.assigneeName,
    'created_by_id': item.createdById,
    'created_by_name': item.createdByName,
    'status': item.status.apiValue,
    'deadline': toUtcIso8601(item.deadline),
    'reminder': item.reminder.apiValue,
    'completed_at': item.completedAt == null
        ? null
        : toUtcIso8601(item.completedAt!),
    'version': item.version,
    'created_at': toUtcIso8601(item.createdAt),
    'updated_at': toUtcIso8601(item.updatedAt),
  };

  Future<List<TaskView>> listForTeam({
    required String accountId,
    required String teamId,
    DateTime? now,
  }) async {
    final rows = await getRecords(
      where: 'account_id = ? AND team_id = ?',
      whereArgs: <Object?>[accountId, teamId],
    );
    final views = <TaskView>[for (final r in rows) r.toDomain(now: now)];
    views.sort((a, b) {
      if (a.isDone != b.isDone) return a.isDone ? 1 : -1;
      final byDate = a.deadline.compareTo(b.deadline);
      return byDate != 0 ? byDate : a.id.compareTo(b.id);
    });
    return views;
  }
}

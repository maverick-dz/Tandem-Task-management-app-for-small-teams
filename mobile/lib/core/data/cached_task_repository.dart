import 'package:tandem/core/data/api_task_repository.dart';
import 'package:tandem/core/data/task_repository.dart';
import 'package:tandem/core/database/tables/sync_meta_table.dart';
import 'package:tandem/core/database/tables/tasks_local_table.dart';
import 'package:tandem/core/database/tables/team_members_local_table.dart';
import 'package:tandem/core/domain/enums/reminder_offset.dart';
import 'package:tandem/core/domain/enums/task_status.dart';
import 'package:tandem/core/domain/models/task_view_model.dart';
import 'package:tandem/core/domain/models/team_member_view_model.dart';
import 'package:tandem/core/network/api_error.dart';

/// Read-through cached [TaskRepository] composing [TaskApiRepo] and local
/// SQLite tables (`tasks_local`, `team_members_local`).
class TaskCachedRepo implements TaskRepository {
  TaskCachedRepo({
    TaskApiRepo? api,
    TasksLocalTable? tasksTable,
    TeamMembersLocalTable? membersTable,
    SyncMetaTable? syncMetaTable,
  }) : _api = api ?? TaskApiRepo(),
       _tasksTable = tasksTable ?? TasksLocalTable.getInstance(),
       _membersTable = membersTable ?? TeamMembersLocalTable.getInstance(),
       _syncMetaTable = syncMetaTable ?? SyncMetaTable.getInstance();

  final TaskApiRepo _api;
  final TasksLocalTable _tasksTable;
  final TeamMembersLocalTable _membersTable;
  final SyncMetaTable _syncMetaTable;

  @override
  Future<List<TaskView>> listTasks({
    required String userId,
    required String teamId,
  }) async {
    try {
      final tasks = await _api.listTasks(userId: userId, teamId: teamId);
      await _tasksTable.replaceAll(
        accountId: userId,
        extraWhere: 'team_id = ?',
        extraWhereArgs: <Object?>[teamId],
        syncKey: '${_tasksTable.tableName}:$teamId',
        items: <TaskLocalRecord>[
          for (final t in tasks) TaskLocalRecord.fromDomain(userId, t),
        ],
      );
      return tasks;
    } on ApiError catch (error) {
      if (!error.isNetwork) rethrow;
      final synced = await _syncMetaTable.lastSyncedAt(
        accountId: userId,
        syncKey: '${_tasksTable.tableName}:$teamId',
      );
      if (synced == null) rethrow;
      return _tasksTable.listForTeam(accountId: userId, teamId: teamId);
    }
  }

  @override
  Future<TaskView> getTask({
    required String userId,
    required String taskId,
  }) async {
    try {
      final task = await _api.getTask(userId: userId, taskId: taskId);
      await _tasksTable.insert(TaskLocalRecord.fromDomain(userId, task));
      return task;
    } on ApiError catch (error) {
      if (!error.isNetwork) rethrow;
      final cached = await _tasksTable.getById(taskId, accountId: userId);
      if (cached == null) rethrow;
      return cached.toDomain();
    }
  }

  @override
  Future<TaskView> createTask({
    required String userId,
    required String teamId,
    required String title,
    required String assigneeId,
    required DateTime deadline,
    String notes = '',
    ReminderOffset reminderOffset = ReminderOffset.oneDayBefore,
  }) async {
    final created = await _api.createTask(
      userId: userId,
      teamId: teamId,
      title: title,
      assigneeId: assigneeId,
      deadline: deadline,
      notes: notes,
      reminderOffset: reminderOffset,
    );
    await _tasksTable.insert(TaskLocalRecord.fromDomain(userId, created));
    return created;
  }

  @override
  Future<TaskView> updateTask({
    required String userId,
    required String taskId,
    required String title,
    required String notes,
    required String assigneeId,
    required DateTime deadline,
    required ReminderOffset reminderOffset,
  }) async {
    final updated = await _api.updateTask(
      userId: userId,
      taskId: taskId,
      title: title,
      notes: notes,
      assigneeId: assigneeId,
      deadline: deadline,
      reminderOffset: reminderOffset,
    );
    await _tasksTable.insert(TaskLocalRecord.fromDomain(userId, updated));
    return updated;
  }

  @override
  Future<TaskView> setStatus({
    required String userId,
    required String taskId,
    required TaskStatus status,
  }) async {
    final cached = await _tasksTable.getById(taskId, accountId: userId);
    final updated = await _api.setStatus(
      userId: userId,
      taskId: taskId,
      status: status,
      version: cached?.version,
    );
    await _tasksTable.insert(TaskLocalRecord.fromDomain(userId, updated));
    return updated;
  }

  @override
  Future<void> deleteTask({
    required String userId,
    required String taskId,
  }) async {
    await _api.deleteTask(userId: userId, taskId: taskId);
    await _tasksTable.delete(taskId, accountId: userId);
  }

  @override
  Future<List<TeamMemberView>> listMembers({
    required String userId,
    required String teamId,
  }) async {
    try {
      final members = await _api.listMembers(userId: userId, teamId: teamId);
      await _membersTable.replaceAll(
        accountId: userId,
        extraWhere: 'team_id = ?',
        extraWhereArgs: <Object?>[teamId],
        syncKey: '${_membersTable.tableName}:$teamId',
        items: <TeamMemberLocalRecord>[
          for (final m in members)
            TeamMemberLocalRecord.fromDomain(
              accountId: userId,
              teamId: teamId,
              model: m,
            ),
        ],
      );
      return members;
    } on ApiError catch (error) {
      if (!error.isNetwork) rethrow;
      final synced = await _syncMetaTable.lastSyncedAt(
        accountId: userId,
        syncKey: '${_membersTable.tableName}:$teamId',
      );
      if (synced == null) rethrow;
      return _membersTable.listForTeam(accountId: userId, teamId: teamId);
    }
  }
}

import 'package:tandem/core/config/app_config.dart';
import 'package:tandem/core/data/cached_task_repository.dart';
import 'package:tandem/core/domain/enums/reminder_offset.dart';
import 'package:tandem/core/domain/enums/task_status.dart';
import 'package:tandem/core/domain/models/task_view_model.dart';
import 'package:tandem/core/domain/models/team_member_view_model.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/mock_errors.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/core/mock/records/membership_record.dart';
import 'package:tandem/core/mock/records/task_record.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/permissions/permission.dart';
import 'package:tandem/core/permissions/role.dart';
import 'package:tandem/core/permissions/role_permissions.dart';

const ApiError _unauthenticated = ApiError(
  kind: ApiErrorKind.unauthenticated,
  code: 'UNAUTHENTICATED',
  statusCode: 401,
);

/// Shared task contract used by Dashboard, Tasks and Progress.
abstract interface class TaskRepository {
  static TaskRepository? _instance;

  /// Returns the singleton [TaskRepository] based on [AppConfig.useMockTasks].
  static TaskRepository getInstance() => _instance ??= AppConfig.useMockTasks
      ? MockTaskRepository(
          store: MockStore.shared(),
          controls: MockControls.fromEnvironment(),
        )
      : TaskCachedRepo();

  /// Replaces the singleton for tests.
  static void setInstance(TaskRepository instance) {
    _instance = instance;
  }

  Future<List<TaskView>> listTasks({
    required String userId,
    required String teamId,
  });

  Future<TaskView> getTask({required String userId, required String taskId});

  Future<TaskView> createTask({
    required String userId,
    required String teamId,
    required String title,
    required String assigneeId,
    required DateTime deadline,
    String notes = '',
    ReminderOffset reminderOffset = ReminderOffset.oneDayBefore,
  });

  Future<TaskView> updateTask({
    required String userId,
    required String taskId,
    required String title,
    required String notes,
    required String assigneeId,
    required DateTime deadline,
    required ReminderOffset reminderOffset,
  });

  Future<TaskView> setStatus({
    required String userId,
    required String taskId,
    required TaskStatus status,
  });

  Future<void> deleteTask({required String userId, required String taskId});

  Future<List<TeamMemberView>> listMembers({
    required String userId,
    required String teamId,
  });
}

/// In-memory [TaskRepository] backed by [MockStore].
class MockTaskRepository implements TaskRepository {
  MockTaskRepository({required MockStore store, required MockControls controls})
    : _store = store,
      _controls = controls;

  final MockStore _store;
  final MockControls _controls;

  @override
  Future<List<TaskView>> listTasks({
    required String userId,
    required String teamId,
  }) async {
    await _controls.simulate();
    final me = _requireMember(userId, teamId);
    _requirePermission(me.role, Permission.viewTeam);
    final list = <TaskView>[
      for (final record in _store.tasksOfTeam(teamId)) _toView(record),
    ];
    list.sort(_compareTasks);
    return list;
  }

  @override
  Future<TaskView> getTask({
    required String userId,
    required String taskId,
  }) async {
    await _controls.simulate();
    _requireActiveUser(userId);
    final record = _store.findTask(taskId);
    if (record == null) throw mockTaskNotFound();
    final me = _requireMember(userId, record.teamId);
    _requirePermission(me.role, Permission.viewTeam);
    return _toView(record);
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
    await _controls.simulate();
    final me = _requireMember(userId, teamId);
    _requirePermission(me.role, Permission.createTask);
    _requirePermission(me.role, Permission.assignTask);
    final record = _store.addTask(
      teamId: teamId,
      title: title,
      notes: notes,
      assigneeId: assigneeId,
      createdById: userId,
      deadline: deadline,
      reminderOffset: reminderOffset,
    );
    return _toView(record);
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
    await _controls.simulate();
    _requireActiveUser(userId);
    final existing = _store.findTask(taskId);
    if (existing == null) throw mockTaskNotFound();
    final me = _requireMember(userId, existing.teamId);
    _requirePermission(me.role, Permission.editTask);
    final updated = _store.updateTask(
      taskId,
      title: title,
      notes: notes,
      assigneeId: assigneeId,
      deadline: deadline,
      reminderOffset: reminderOffset,
    );
    return _toView(updated);
  }

  @override
  Future<TaskView> setStatus({
    required String userId,
    required String taskId,
    required TaskStatus status,
  }) async {
    await _controls.simulate();
    _requireActiveUser(userId);
    final existing = _store.findTask(taskId);
    if (existing == null) throw mockTaskNotFound();
    final me = _requireMember(userId, existing.teamId);
    final canEditAny = can(me.role, Permission.editTask);
    if (!canEditAny) {
      _requirePermission(me.role, Permission.changeOwnTaskStatus);
      if (existing.assigneeId != userId) throw mockNotAssignee();
    }
    final updated = _store.setTaskStatus(taskId, status);
    return _toView(updated);
  }

  @override
  Future<void> deleteTask({
    required String userId,
    required String taskId,
  }) async {
    await _controls.simulate();
    _requireActiveUser(userId);
    final existing = _store.findTask(taskId);
    if (existing == null) throw mockTaskNotFound();
    final me = _requireMember(userId, existing.teamId);
    _requirePermission(me.role, Permission.deleteTask);
    _store.deleteTask(taskId);
  }

  @override
  Future<List<TeamMemberView>> listMembers({
    required String userId,
    required String teamId,
  }) async {
    await _controls.simulate();
    final me = _requireMember(userId, teamId);
    _requirePermission(me.role, Permission.viewTeam);
    final admins = _store.adminCount(teamId);
    final views = <TeamMemberView>[
      for (final m in _store.membersOf(teamId))
        TeamMemberView(
          userId: m.userId,
          fullName: _store.findUser(m.userId)?.fullName ?? '',
          role: m.role,
          joinedAt: m.joinedAt,
          isCurrentUser: m.userId == userId,
          isLastAdmin: m.role == Role.admin && admins == 1,
        ),
    ];
    views.sort((a, b) {
      final byRole = a.role.index.compareTo(b.role.index);
      if (byRole != 0) return byRole;
      final byName = a.fullName.toLowerCase().compareTo(
        b.fullName.toLowerCase(),
      );
      return byName != 0 ? byName : a.userId.compareTo(b.userId);
    });
    return views;
  }

  void _requireActiveUser(String userId) {
    final user = _store.findUser(userId);
    if (user == null || !user.isActive) throw _unauthenticated;
  }

  MembershipRecord _requireMember(String userId, String teamId) {
    _requireActiveUser(userId);
    if (_store.findTeam(teamId) == null) throw mockNotFound();
    final membership = _store.findMembership(teamId, userId);
    if (membership == null) throw mockNotFound();
    return membership;
  }

  void _requirePermission(Role role, Permission permission) {
    if (!can(role, permission)) throw mockForbidden();
  }

  TaskView _toView(TaskRecord record) {
    final now = _store.clock.now().toLocal();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final localDeadline = record.deadline.toLocal();
    final dueDay = DateTime(
      localDeadline.year,
      localDeadline.month,
      localDeadline.day,
    );
    final isDone = record.status == TaskStatus.done;
    final isOverdue = !isDone && localDeadline.isBefore(now);
    final dueTomorrow = !isDone && !isOverdue && dueDay == tomorrow;

    final assignee = _store.findUser(record.assigneeId);
    final creator = _store.findUser(record.createdById);
    return TaskView(
      id: record.id,
      teamId: record.teamId,
      title: record.title,
      notes: record.notes,
      assigneeId: record.assigneeId,
      assigneeName: assignee?.fullName ?? '',
      createdById: record.createdById,
      createdByName: creator?.fullName ?? '',
      deadline: record.deadline,
      reminderOffset: record.reminderOffset,
      status: record.status,
      createdAt: record.createdAt,
      completedAt: record.completedAt,
      isOverdue: isOverdue,
      dueTomorrow: dueTomorrow,
      version: record.version,
    );
  }

  static int _compareTasks(TaskView a, TaskView b) {
    if (a.isDone != b.isDone) return a.isDone ? 1 : -1;
    final byDate = a.deadline.compareTo(b.deadline);
    return byDate != 0 ? byDate : a.id.compareTo(b.id);
  }
}

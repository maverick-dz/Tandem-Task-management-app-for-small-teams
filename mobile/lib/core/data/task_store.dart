import 'dart:async';

import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/data/task_repository.dart';
import 'package:tandem/core/domain/enums/reminder_offset.dart';
import 'package:tandem/core/domain/enums/task_status.dart';
import 'package:tandem/core/domain/models/task_view_model.dart';
import 'package:tandem/core/domain/models/team_member_view_model.dart';
import 'package:tandem/core/state/load_cubit.dart';

/// Shared task list of the active team.
///
/// Dashboard, Tasks, Task detail and Progress all read from this cubit, so
/// changing a status or adding/editing/deleting a task updates every screen at
/// once.
class TaskStoreCubit extends LoadCubit<List<TaskView>> {
  TaskStoreCubit({
    required TaskRepository repository,
    required AuthCubit authCubit,
    required ActiveTeamCubit activeTeamCubit,
  }) : _repository = repository,
       _authCubit = authCubit,
       _activeTeamCubit = activeTeamCubit,
       _lastUserId = authCubit.state.user?.id,
       _lastTeamId = activeTeamCubit.state.teamId {
    track(authCubit.stream.listen((_) => _onContextChanged()));
    track(activeTeamCubit.stream.listen((_) => _onContextChanged()));
    unawaited(load());
  }

  final TaskRepository _repository;
  final AuthCubit _authCubit;
  final ActiveTeamCubit _activeTeamCubit;

  String? _lastUserId;
  String? _lastTeamId;

  void _onContextChanged() {
    final nextUserId = _authCubit.state.user?.id;
    final nextTeamId = _activeTeamCubit.state.teamId;
    if (nextUserId == _lastUserId && nextTeamId == _lastTeamId) return;
    _lastUserId = nextUserId;
    _lastTeamId = nextTeamId;
    if (!isClosed) unawaited(restart());
  }

  @override
  Future<List<TaskView>> fetch() async {
    final userId = _authCubit.state.user?.id;
    final teamId = _activeTeamCubit.state.teamId;
    if (userId == null || teamId == null) return const <TaskView>[];
    return _repository.listTasks(userId: userId, teamId: teamId);
  }

  Future<TaskView> createTask({
    required String title,
    required String assigneeId,
    required DateTime deadline,
    String notes = '',
    ReminderOffset reminderOffset = ReminderOffset.oneDayBefore,
  }) async {
    final userId = _authCubit.state.user!.id;
    final teamId = _activeTeamCubit.state.teamId!;
    final created = await _repository.createTask(
      userId: userId,
      teamId: teamId,
      title: title,
      notes: notes,
      assigneeId: assigneeId,
      deadline: deadline,
      reminderOffset: reminderOffset,
    );
    if (!isClosed) await reloadQuietly();
    return created;
  }

  Future<TaskView> updateTask({
    required String taskId,
    required String title,
    required String notes,
    required String assigneeId,
    required DateTime deadline,
    required ReminderOffset reminderOffset,
  }) async {
    final userId = _authCubit.state.user!.id;
    final updated = await _repository.updateTask(
      userId: userId,
      taskId: taskId,
      title: title,
      notes: notes,
      assigneeId: assigneeId,
      deadline: deadline,
      reminderOffset: reminderOffset,
    );
    if (!isClosed) await reloadQuietly();
    return updated;
  }

  Future<TaskView> setStatus(String taskId, TaskStatus status) async {
    final userId = _authCubit.state.user!.id;
    final updated = await _repository.setStatus(
      userId: userId,
      taskId: taskId,
      status: status,
    );
    if (!isClosed) await reloadQuietly();
    return updated;
  }

  Future<void> deleteTask(String taskId) async {
    final userId = _authCubit.state.user!.id;
    await _repository.deleteTask(userId: userId, taskId: taskId);
    if (!isClosed) await reloadQuietly();
  }
}

/// Active team members, exposed in core so Dashboard, Progress and Tasks can
/// read them without importing `features/teams/`.
class ActiveTeamMembersCubit extends LoadCubit<List<TeamMemberView>> {
  ActiveTeamMembersCubit({
    required TaskRepository repository,
    required AuthCubit authCubit,
    required ActiveTeamCubit activeTeamCubit,
  }) : _repository = repository,
       _authCubit = authCubit,
       _activeTeamCubit = activeTeamCubit,
       _lastUserId = authCubit.state.user?.id,
       _lastTeamId = activeTeamCubit.state.teamId {
    track(authCubit.stream.listen((_) => _onContextChanged()));
    track(activeTeamCubit.stream.listen((_) => _onContextChanged()));
    unawaited(load());
  }

  final TaskRepository _repository;
  final AuthCubit _authCubit;
  final ActiveTeamCubit _activeTeamCubit;

  String? _lastUserId;
  String? _lastTeamId;

  void _onContextChanged() {
    final nextUserId = _authCubit.state.user?.id;
    final nextTeamId = _activeTeamCubit.state.teamId;
    if (nextUserId == _lastUserId && nextTeamId == _lastTeamId) return;
    _lastUserId = nextUserId;
    _lastTeamId = nextTeamId;
    if (!isClosed) unawaited(restart());
  }

  @override
  Future<List<TeamMemberView>> fetch() async {
    final userId = _authCubit.state.user?.id;
    final teamId = _activeTeamCubit.state.teamId;
    if (userId == null || teamId == null) return const <TeamMemberView>[];
    return _repository.listMembers(userId: userId, teamId: teamId);
  }
}

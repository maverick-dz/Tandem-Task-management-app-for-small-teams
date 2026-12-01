import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/data/task_repository.dart';
import 'package:tandem/core/domain/enums/reminder_offset.dart';
import 'package:tandem/core/domain/enums/task_status.dart';
import 'package:tandem/core/domain/models/task_view_model.dart';
import 'package:tandem/core/domain/models/team_member_view_model.dart';

/// Shared task list of the active team.
///
/// Dashboard, Tasks, Task detail and Progress all read from this notifier, so
/// changing a status or adding/editing/deleting a task updates every screen at
/// once.
class TaskStoreNotifier extends AsyncNotifier<List<TaskView>> {
  int _epoch = 0;

  @override
  Future<List<TaskView>> build() async {
    final userId = ref.watch(signedInUserProvider.select((u) => u?.id));
    final teamId = ref.watch(activeTeamIdProvider);
    _epoch++;
    if (userId == null || teamId == null) return const <TaskView>[];
    return ref
        .read(taskRepositoryProvider)
        .listTasks(userId: userId, teamId: teamId);
  }

  Future<void> reload() async {
    final userId = ref.read(signedInUserProvider)?.id;
    final teamId = ref.read(activeTeamIdProvider);
    if (userId == null || teamId == null) return;
    final epoch = _epoch;
    final tasks = await ref
        .read(taskRepositoryProvider)
        .listTasks(userId: userId, teamId: teamId);
    if (!ref.mounted || epoch != _epoch) return;
    state = AsyncData<List<TaskView>>(tasks);
  }

  Future<TaskView> createTask({
    required String title,
    required String assigneeId,
    required DateTime deadline,
    String notes = '',
    ReminderOffset reminderOffset = ReminderOffset.oneDayBefore,
  }) async {
    final userId = ref.read(signedInUserProvider)!.id;
    final teamId = ref.read(activeTeamIdProvider)!;
    final created = await ref
        .read(taskRepositoryProvider)
        .createTask(
          userId: userId,
          teamId: teamId,
          title: title,
          notes: notes,
          assigneeId: assigneeId,
          deadline: deadline,
          reminderOffset: reminderOffset,
        );
    await _reloadQuietly();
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
    final userId = ref.read(signedInUserProvider)!.id;
    final updated = await ref
        .read(taskRepositoryProvider)
        .updateTask(
          userId: userId,
          taskId: taskId,
          title: title,
          notes: notes,
          assigneeId: assigneeId,
          deadline: deadline,
          reminderOffset: reminderOffset,
        );
    await _reloadQuietly();
    return updated;
  }

  Future<TaskView> setStatus(String taskId, TaskStatus status) async {
    final userId = ref.read(signedInUserProvider)!.id;
    final updated = await ref
        .read(taskRepositoryProvider)
        .setStatus(userId: userId, taskId: taskId, status: status);
    await _reloadQuietly();
    return updated;
  }

  Future<void> deleteTask(String taskId) async {
    final userId = ref.read(signedInUserProvider)!.id;
    await ref
        .read(taskRepositoryProvider)
        .deleteTask(userId: userId, taskId: taskId);
    await _reloadQuietly();
  }

  Future<void> _reloadQuietly() async {
    try {
      await reload();
    } on Object {
      // Keep the existing list if the follow-up refresh fails.
    }
  }
}

final taskStoreProvider =
    AsyncNotifierProvider<TaskStoreNotifier, List<TaskView>>(
      TaskStoreNotifier.new,
      retry: (_, _) => null,
    );

/// Active team members, exposed in core so Dashboard, Progress and Tasks can
/// read them without importing `features/teams/`.
final activeTeamMembersProvider = FutureProvider<List<TeamMemberView>>((
  ref,
) async {
  final userId = ref.watch(signedInUserProvider.select((u) => u?.id));
  final teamId = ref.watch(activeTeamIdProvider);
  if (userId == null || teamId == null) return const <TeamMemberView>[];
  return ref
      .read(taskRepositoryProvider)
      .listMembers(userId: userId, teamId: teamId);
});

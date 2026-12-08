import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/mock_errors.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/features/tasks/data/board_repository.dart';
import 'package:tandem/features/tasks/data/models/board_models.dart';

/// In-memory [BoardRepository] backed by [MockStore].
class BoardMockRepo implements BoardRepository {
  BoardMockRepo({required this.store, required this.controls});

  final MockStore store;
  final MockControls controls;

  @override
  Future<BoardLoad> loadBoard(String teamId) async {
    await controls.simulate();
    if (store.findTeam(teamId) == null) throw mockNotFound();
    final now = store.clock.now().toLocal();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));

    final todo = <BoardCardModel>[];
    final inProgress = <BoardCardModel>[];
    final done = <BoardCardModel>[];

    for (final record in store.tasksOfTeam(teamId)) {
      final localDeadline = record.deadline.toLocal();
      final dueDay = DateTime(
        localDeadline.year,
        localDeadline.month,
        localDeadline.day,
      );
      final isDone = record.status == TaskStatus.done;
      final isOverdue = !isDone && localDeadline.isBefore(now);
      final dueTomorrow = !isDone && !isOverdue && dueDay == tomorrow;
      final assignee = store.findUser(record.assigneeId);

      final card = BoardCardModel(
        id: record.id,
        title: record.title,
        status: record.status,
        deadline: record.deadline,
        assignee: assignee == null
            ? null
            : BoardAssignee(id: assignee.id, fullName: assignee.fullName),
        isOverdue: isOverdue,
        dueTomorrow: dueTomorrow,
        version: record.version,
      );

      switch (record.status) {
        case TaskStatus.todo:
          todo.add(card);
        case TaskStatus.inProgress:
          inProgress.add(card);
        case TaskStatus.done:
          done.add(card);
      }
    }

    return BoardLoad(
      board: BoardModel(todo: todo, inProgress: inProgress, done: done),
    );
  }

  @override
  Future<StatusChangeResult> changeStatus({
    required String taskId,
    required TaskStatus status,
    int? version,
  }) async {
    await controls.simulate();
    final existing = store.findTask(taskId);
    if (existing == null) throw mockTaskNotFound();
    if (version != null && existing.version != version) {
      throw mockTaskConflict();
    }
    final updated = store.setTaskStatus(taskId, status);
    final now = store.clock.now().toLocal();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final localDeadline = updated.deadline.toLocal();
    final dueDay = DateTime(
      localDeadline.year,
      localDeadline.month,
      localDeadline.day,
    );
    final isDone = updated.status == TaskStatus.done;
    final isOverdue = !isDone && localDeadline.isBefore(now);
    final dueTomorrow = !isDone && !isOverdue && dueDay == tomorrow;

    return StatusChangeResult(
      id: updated.id,
      status: updated.status,
      version: updated.version,
      completedAt: updated.completedAt,
      isOverdue: isOverdue,
      dueTomorrow: dueTomorrow,
    );
  }
}

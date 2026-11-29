import 'models/task_model.dart';
import 'task_repository.dart';

/// Local-only repository for UI development. No HTTP requests are made here.
/// Keep this class for previews/tests and inject an API repository later.
class InMemoryTaskRepository implements TaskRepository {
  InMemoryTaskRepository({List<TaskModel>? initialTasks})
      : _tasks = List<TaskModel>.of(initialTasks ?? _sampleTasks());

  final List<TaskModel> _tasks;

  @override
  Future<List<TaskModel>> getTasks({String? assigneeId}) async {
    final result = (assigneeId == null
        ? _tasks
        : _tasks.where((task) => task.assigneeId == assigneeId)).toList();
    result.sort((a, b) {
      if (a.status == TaskStatus.done && b.status != TaskStatus.done) return 1;
      if (b.status == TaskStatus.done && a.status != TaskStatus.done) return -1;
      return a.dueAt.compareTo(b.dueAt);
    });
    return List.unmodifiable(result);
  }

  @override
  Future<TaskModel> createTask(TaskModel task) async {
    final created = TaskModel(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: task.title,
      notes: task.notes,
      assigneeId: task.assigneeId,
      assigneeName: task.assigneeName,
      assignedBy: task.assignedBy,
      dueAt: task.dueAt,
      reminder: task.reminder,
      status: task.status,
      checklist: task.checklist,
      comments: task.comments,
    );
    _tasks.add(created);
    return created;
  }

  @override
  Future<TaskModel> updateTask(TaskModel task) async {
    final index = _tasks.indexWhere((item) => item.id == task.id);
    if (index == -1) throw StateError('Task ${task.id} was not found.');
    _tasks[index] = task;
    return task;
  }

  @override
  Future<void> deleteTask(String taskId) async {
    _tasks.removeWhere((task) => task.id == taskId);
  }
}

List<TaskModel> _sampleTasks() {
  final now = DateTime.now();
  DateTime day(int offset, [int hour = 17]) =>
      DateTime(now.year, now.month, now.day + offset, hour);

  return [
    TaskModel(
      id: 'task-001',
      title: 'Draft survey questions',
      notes: 'Prepare the first version of the shared survey.',
      assigneeId: 'sara',
      assigneeName: 'Sara',
      assignedBy: 'Lina',
      dueAt: day(5),
      reminder: '1 day before',
      status: TaskStatus.inProgress,
      checklist: const [
        TaskChecklistItem(id: 'c1', title: 'Pick eight core questions', isDone: true),
        TaskChecklistItem(id: 'c2', title: 'Check wording with Omar', isDone: true),
        TaskChecklistItem(id: 'c3', title: 'Add to the shared form', isDone: true),
      ],
      comments: [
        TaskComment(
          id: 'm1',
          authorId: 'lina',
          authorName: 'Lina',
          message: 'Keep it under ten questions.',
          createdAt: now.subtract(const Duration(hours: 30)),
        ),
        TaskComment(
          id: 'm2',
          authorId: 'omar',
          authorName: 'Omar',
          message: 'I can proof it the day before.',
          createdAt: now.subtract(const Duration(hours: 6)),
        ),
      ],
    ),
    TaskModel(
      id: 'task-002',
      title: 'Interview schedule',
      assigneeId: 'sara',
      assigneeName: 'Sara',
      dueAt: day(4),
      status: TaskStatus.inProgress,
    ),
    TaskModel(
      id: 'task-003',
      title: 'Send consent forms',
      assigneeId: 'sara',
      assigneeName: 'Sara',
      dueAt: day(-1),
      status: TaskStatus.todo,
    ),
    TaskModel(
      id: 'task-004',
      title: 'Find five sources',
      assigneeId: 'sara',
      assigneeName: 'Sara',
      dueAt: day(-1),
      status: TaskStatus.done,
    ),
    TaskModel(
      id: 'task-005',
      title: 'Book the presentation room',
      assigneeId: 'lina',
      assigneeName: 'Lina',
      dueAt: day(1),
      status: TaskStatus.todo,
    ),
    TaskModel(
      id: 'task-006',
      title: 'Literature review summary',
      assigneeId: 'omar',
      assigneeName: 'Omar',
      dueAt: day(3),
      status: TaskStatus.todo,
    ),
    TaskModel(
      id: 'task-007',
      title: 'Budget sheet',
      assigneeId: 'yacine',
      assigneeName: 'Yacine',
      dueAt: day(4),
      status: TaskStatus.todo,
    ),
    // Extra local demo rows keep progress totals aligned with the reference
    // sheet: 12 done, 3 in progress, and 5 to do across 20 tasks.
    TaskModel(id: 'task-008', title: 'Prepare project brief', assigneeId: 'lina', assigneeName: 'Lina', dueAt: day(-1), status: TaskStatus.done),
    TaskModel(id: 'task-009', title: 'Confirm room equipment', assigneeId: 'lina', assigneeName: 'Lina', dueAt: day(-1), status: TaskStatus.done),
    TaskModel(id: 'task-010', title: 'Review presentation outline', assigneeId: 'lina', assigneeName: 'Lina', dueAt: day(-1), status: TaskStatus.done),
    TaskModel(id: 'task-011', title: 'Collect team availability', assigneeId: 'lina', assigneeName: 'Lina', dueAt: day(-1), status: TaskStatus.done),
    TaskModel(id: 'task-012', title: 'Prepare final slides', assigneeId: 'lina', assigneeName: 'Lina', dueAt: day(5), status: TaskStatus.inProgress),
    TaskModel(id: 'task-013', title: 'Update meeting notes', assigneeId: 'omar', assigneeName: 'Omar', dueAt: day(-1), status: TaskStatus.done),
    TaskModel(id: 'task-014', title: 'Check source citations', assigneeId: 'omar', assigneeName: 'Omar', dueAt: day(-1), status: TaskStatus.done),
    TaskModel(id: 'task-015', title: 'Format the literature review', assigneeId: 'omar', assigneeName: 'Omar', dueAt: day(-1), status: TaskStatus.done),
    TaskModel(id: 'task-016', title: 'Prepare survey introduction', assigneeId: 'sara', assigneeName: 'Sara', dueAt: day(-1), status: TaskStatus.done),
    TaskModel(id: 'task-017', title: 'Review survey responses', assigneeId: 'sara', assigneeName: 'Sara', dueAt: day(-1), status: TaskStatus.done),
    TaskModel(id: 'task-019', title: 'Draft budget estimates', assigneeId: 'yacine', assigneeName: 'Yacine', dueAt: day(-1), status: TaskStatus.done),
    TaskModel(id: 'task-020', title: 'Compare supplier prices', assigneeId: 'yacine', assigneeName: 'Yacine', dueAt: day(5), status: TaskStatus.todo),
    TaskModel(id: 'task-021', title: 'Check printing requirements', assigneeId: 'yacine', assigneeName: 'Yacine', dueAt: day(-1), status: TaskStatus.done),
  ];
}

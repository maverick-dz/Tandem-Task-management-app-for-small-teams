enum TaskStatus { todo, inProgress, done }

class TaskChecklistItem {
  const TaskChecklistItem({required this.id, required this.title, this.isDone = false});

  final String id;
  final String title;
  final bool isDone;

  TaskChecklistItem copyWith({String? title, bool? isDone}) => TaskChecklistItem(
        id: id,
        title: title ?? this.title,
        isDone: isDone ?? this.isDone,
      );
}

class TaskComment {
  const TaskComment({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.message,
    required this.createdAt,
  });

  final String id;
  final String authorId;
  final String authorName;
  final String message;
  final DateTime createdAt;
}

class TaskModel {
  const TaskModel({
    required this.id,
    required this.title,
    required this.assigneeId,
    required this.assigneeName,
    required this.dueAt,
    this.notes = '',
    this.reminder = 'On the day',
    this.status = TaskStatus.todo,
    this.assignedBy = 'Lina',
    this.checklist = const [],
    this.comments = const [],
  });

  final String id;
  final String title;
  final String notes;
  final String assigneeId;
  final String assigneeName;
  final String assignedBy;
  final DateTime dueAt;
  final String reminder;
  final TaskStatus status;
  final List<TaskChecklistItem> checklist;
  final List<TaskComment> comments;

  TaskModel copyWith({
    String? title,
    String? notes,
    String? assigneeId,
    String? assigneeName,
    String? assignedBy,
    DateTime? dueAt,
    String? reminder,
    TaskStatus? status,
    List<TaskChecklistItem>? checklist,
    List<TaskComment>? comments,
  }) {
    return TaskModel(
      id: id,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      assigneeId: assigneeId ?? this.assigneeId,
      assigneeName: assigneeName ?? this.assigneeName,
      assignedBy: assignedBy ?? this.assignedBy,
      dueAt: dueAt ?? this.dueAt,
      reminder: reminder ?? this.reminder,
      status: status ?? this.status,
      checklist: checklist ?? this.checklist,
      comments: comments ?? this.comments,
    );
  }
}

String taskStatusLabel(TaskStatus status) {
  switch (status) {
    case TaskStatus.todo:
      return 'To do';
    case TaskStatus.inProgress:
      return 'In progress';
    case TaskStatus.done:
      return 'Done';
  }
}

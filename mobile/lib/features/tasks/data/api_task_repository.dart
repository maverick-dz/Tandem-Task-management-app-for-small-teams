import '../../../dev_preview/api_client.dart';
import 'models/task_model.dart';
import 'task_repository.dart';

/// FastAPI implementation used by the local temporary backend.
class ApiTaskRepository implements TaskRepository {
  ApiTaskRepository({required this.client});

  final TandemApiClient client;

  @override
  Future<List<TaskModel>> getTasks({String? assigneeId}) async {
    final query = assigneeId == null || assigneeId.isEmpty
        ? ''
        : '?assignee_id=${Uri.encodeQueryComponent(assigneeId)}';
    final data = await client.get('/api/v1/tasks$query') as List<dynamic>;
    return data
        .map((item) => _taskFromJson(Map<String, dynamic>.from(item as Map)))
        .toList(growable: false);
  }

  @override
  Future<TaskModel> createTask(TaskModel task) async {
    final data = await client.post('/api/v1/tasks', _taskToJson(task));
    return _taskFromJson(Map<String, dynamic>.from(data as Map));
  }

  @override
  Future<TaskModel> updateTask(TaskModel task) async {
    final data = await client.patch(
      '/api/v1/tasks/${Uri.encodeComponent(task.id)}',
      _taskToJson(task),
    );
    return _taskFromJson(Map<String, dynamic>.from(data as Map));
  }

  @override
  Future<void> deleteTask(String taskId) =>
      client.delete('/api/v1/tasks/${Uri.encodeComponent(taskId)}');

  Map<String, dynamic> _taskToJson(TaskModel task) => {
        'title': task.title,
        'notes': task.notes,
        'assignee_id': task.assigneeId,
        'assignee_name': task.assigneeName,
        'assigned_by': task.assignedBy,
        'due_at': task.dueAt.toIso8601String(),
        'reminder': task.reminder,
        'status': _statusToJson(task.status),
        'checklist': task.checklist
            .map((item) => {
                  'id': item.id,
                  'title': item.title,
                  'is_done': item.isDone,
                })
            .toList(),
        'comments': task.comments
            .map((comment) => {
                  'id': comment.id,
                  'author_id': comment.authorId,
                  'author_name': comment.authorName,
                  'message': comment.message,
                  'created_at': comment.createdAt.toIso8601String(),
                })
            .toList(),
      };

  TaskModel _taskFromJson(Map<String, dynamic> json) {
    final checklistJson = (json['checklist'] as List<dynamic>? ?? const []);
    final commentsJson = (json['comments'] as List<dynamic>? ?? const []);
    return TaskModel(
      id: json['id'].toString(),
      title: (json['title'] ?? '').toString(),
      notes: (json['notes'] ?? '').toString(),
      assigneeId: (json['assignee_id'] ?? '').toString(),
      assigneeName: (json['assignee_name'] ?? '').toString(),
      assignedBy: (json['assigned_by'] ?? '').toString(),
      dueAt: DateTime.parse(json['due_at'].toString()).toLocal(),
      reminder: (json['reminder'] ?? 'On the day').toString(),
      status: _statusFromJson((json['status'] ?? 'todo').toString()),
      checklist: checklistJson
          .map((item) => Map<String, dynamic>.from(item as Map))
          .map((item) => TaskChecklistItem(
                id: item['id'].toString(),
                title: (item['title'] ?? '').toString(),
                isDone: item['is_done'] == true,
              ))
          .toList(growable: false),
      comments: commentsJson
          .map((item) => Map<String, dynamic>.from(item as Map))
          .map((item) => TaskComment(
                id: item['id'].toString(),
                authorId: (item['author_id'] ?? '').toString(),
                authorName: (item['author_name'] ?? '').toString(),
                message: (item['message'] ?? '').toString(),
                createdAt: DateTime.parse(item['created_at'].toString()).toLocal(),
              ))
          .toList(growable: false),
    );
  }

  String _statusToJson(TaskStatus status) {
    switch (status) {
      case TaskStatus.todo:
        return 'todo';
      case TaskStatus.inProgress:
        return 'inProgress';
      case TaskStatus.done:
        return 'done';
    }
  }

  TaskStatus _statusFromJson(String status) {
    switch (status) {
      case 'inProgress':
        return TaskStatus.inProgress;
      case 'done':
        return TaskStatus.done;
      case 'todo':
      default:
        return TaskStatus.todo;
    }
  }
}

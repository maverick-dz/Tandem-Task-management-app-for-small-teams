import 'models/task_model.dart';

/// Contract used by the task UI. Replace the demo implementation with an
/// API-backed implementation when the FastAPI endpoints are ready.
abstract class TaskRepository {
  Future<List<TaskModel>> getTasks({String? assigneeId});
  Future<TaskModel> createTask(TaskModel task);
  Future<TaskModel> updateTask(TaskModel task);
  Future<void> deleteTask(String taskId);
}

import 'package:dio/dio.dart';
import 'package:tandem/core/data/dto/dto_parsers.dart';
import 'package:tandem/core/data/dto/task_dto.dart';
import 'package:tandem/core/data/dto/team_member_dto.dart';
import 'package:tandem/core/data/task_repository.dart';
import 'package:tandem/core/domain/enums/reminder_offset.dart';
import 'package:tandem/core/domain/enums/task_status.dart';
import 'package:tandem/core/domain/models/task_view_model.dart';
import 'package:tandem/core/domain/models/team_member_view_model.dart';
import 'package:tandem/core/network/api_client.dart';

/// Remote-only [TaskRepository] backed by the FastAPI backend via [Dio].
class TaskApiRepo implements TaskRepository {
  TaskApiRepo({Dio? dio}) : _dio = dio ?? ApiClient.getInstance().dio;

  final Dio _dio;

  @override
  Future<List<TaskView>> listTasks({
    required String userId,
    required String teamId,
  }) async {
    final response = await guardApi(
      () => _dio.get<List<dynamic>>('/teams/$teamId/tasks'),
    );
    final list = response.data ?? const <dynamic>[];
    final tasks = <TaskView>[];
    for (final item in list) {
      if (item is Map<String, dynamic>) {
        final dto = TaskDto.fromJson(item);
        if (!dto.isDeleted) tasks.add(dto.toDomain());
      }
    }
    return tasks;
  }

  @override
  Future<TaskView> getTask({
    required String userId,
    required String taskId,
  }) async {
    final response = await guardApi(
      () => _dio.get<Map<String, dynamic>>('/tasks/$taskId'),
    );
    return TaskDto.fromJson(response.data!).toDomain();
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
    final response = await guardApi(
      () => _dio.post<Map<String, dynamic>>(
        '/teams/$teamId/tasks',
        data: <String, dynamic>{
          'title': title.trim(),
          'notes': notes,
          'assignee_id': assigneeId,
          'deadline': toUtcIso8601(deadline),
          'reminder_offset': reminderOffset.apiValue,
        },
      ),
    );
    return TaskDto.fromJson(response.data!).toDomain();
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
    final response = await guardApi(
      () => _dio.put<Map<String, dynamic>>(
        '/tasks/$taskId',
        data: <String, dynamic>{
          'title': title.trim(),
          'notes': notes,
          'assignee_id': assigneeId,
          'deadline': toUtcIso8601(deadline),
          'reminder_offset': reminderOffset.apiValue,
        },
      ),
    );
    return TaskDto.fromJson(response.data!).toDomain();
  }

  @override
  Future<TaskView> setStatus({
    required String userId,
    required String taskId,
    required TaskStatus status,
    int? version,
  }) async {
    final response = await guardApi(
      () => _dio.patch<Map<String, dynamic>>(
        '/tasks/$taskId/status',
        data: <String, dynamic>{
          'status': status.apiValue,
          'version': ?version,
        },
      ),
    );
    final data = response.data!;
    if (data.containsKey('title')) {
      return TaskDto.fromJson(data).toDomain();
    }
    return getTask(userId: userId, taskId: taskId);
  }

  @override
  Future<void> deleteTask({
    required String userId,
    required String taskId,
  }) => guardApi(() => _dio.delete<void>('/tasks/$taskId'));

  @override
  Future<List<TeamMemberView>> listMembers({
    required String userId,
    required String teamId,
  }) async {
    final response = await guardApi(
      () => _dio.get<List<dynamic>>('/teams/$teamId/members'),
    );
    final list = response.data ?? const <dynamic>[];
    return <TeamMemberView>[
      for (final item in list)
        if (item is Map<String, dynamic>)
          TeamMemberDto.fromJson(item).toDomain(currentUserId: userId),
    ];
  }
}

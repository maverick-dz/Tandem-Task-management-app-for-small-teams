import 'package:dio/dio.dart';
import 'package:tandem/core/network/api_client.dart';
import 'package:tandem/features/tasks/data/comments_repository.dart';
import 'package:tandem/features/tasks/data/models/comment_view_model.dart';

class CommentsApiRepo implements CommentsRepository {
  CommentsApiRepo({Dio? dio}) : _dio = dio ?? ApiClient.getInstance().dio;

  final Dio _dio;

  @override
  Future<List<CommentView>> listComments(String taskId) async {
    final response = await guardApi(
      () => _dio.get<List<dynamic>>('/tasks/$taskId/comments'),
    );
    return (response.data ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(CommentView.fromJson)
        .toList(growable: false);
  }

  @override
  Future<CommentView> createComment(String taskId, String body) async {
    final response = await guardApi(
      () => _dio.post<Map<String, dynamic>>(
        '/tasks/$taskId/comments',
        data: <String, dynamic>{'body': body.trim()},
      ),
    );
    return CommentView.fromJson(response.data!);
  }

  @override
  Future<CommentView> updateComment(String commentId, String body) async {
    final response = await guardApi(
      () => _dio.patch<Map<String, dynamic>>(
        '/comments/$commentId',
        data: <String, dynamic>{'body': body.trim()},
      ),
    );
    return CommentView.fromJson(response.data!);
  }

  @override
  Future<void> deleteComment(String commentId) => guardApi(
        () => _dio.delete<void>('/comments/$commentId'),
      );
}

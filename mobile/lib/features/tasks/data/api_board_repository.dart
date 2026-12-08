import 'package:dio/dio.dart';
import 'package:tandem/core/network/api_client.dart';
import 'package:tandem/features/tasks/data/board_repository.dart';
import 'package:tandem/features/tasks/data/models/board_models.dart';

/// Remote-only [BoardRepository] backed by the FastAPI backend via [Dio].
class BoardApiRepo implements BoardRepository {
  BoardApiRepo({Dio? dio}) : _dio = dio ?? ApiClient.getInstance().dio;

  final Dio _dio;

  @override
  Future<BoardLoad> loadBoard(String teamId) async {
    final response = await guardApi(
      () => _dio.get<Map<String, dynamic>>('/teams/$teamId/board'),
    );
    return BoardLoad(board: BoardModel.fromJson(response.data!));
  }

  @override
  Future<StatusChangeResult> changeStatus({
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
    return StatusChangeResult.fromJson(response.data!);
  }
}

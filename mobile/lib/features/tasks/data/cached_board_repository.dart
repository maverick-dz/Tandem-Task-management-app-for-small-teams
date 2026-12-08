import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/storage/json_cache.dart';
import 'package:tandem/features/tasks/data/api_board_repository.dart';
import 'package:tandem/features/tasks/data/board_repository.dart';
import 'package:tandem/features/tasks/data/models/board_models.dart';

/// Read-through cached [BoardRepository] composing [BoardApiRepo] and
/// [JsonCache].
class BoardCachedRepo implements BoardRepository {
  BoardCachedRepo({BoardApiRepo? api, JsonCache? cache})
    : _api = api ?? BoardApiRepo(),
      _cache = cache ?? SharedPreferencesJsonCache();

  final BoardApiRepo _api;
  final JsonCache _cache;

  static String _key(String teamId) => 'board.$teamId';

  @override
  Future<BoardLoad> loadBoard(String teamId) async {
    try {
      final loaded = await _api.loadBoard(teamId);
      await _cache.write(_key(teamId), loaded.board.toJson());
      return loaded;
    } on ApiError catch (error) {
      if (!error.isNetwork) rethrow;
      final cached = await _cache.read(_key(teamId));
      if (cached is Map<String, dynamic>) {
        return BoardLoad(board: BoardModel.fromJson(cached), fromCache: true);
      }
      rethrow;
    }
  }

  @override
  Future<StatusChangeResult> changeStatus({
    required String taskId,
    required TaskStatus status,
    int? version,
  }) => _api.changeStatus(taskId: taskId, status: status, version: version);
}

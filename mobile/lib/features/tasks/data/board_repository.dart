import 'package:tandem/core/config/app_config.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/features/tasks/data/cached_board_repository.dart';
import 'package:tandem/features/tasks/data/mock_board_repository.dart';
import 'package:tandem/features/tasks/data/models/board_models.dart';

/// A board, and whether it came from the phone's copy instead of the server.
class BoardLoad {
  const BoardLoad({required this.board, this.fromCache = false});

  final BoardModel board;

  /// True when the phone was offline and the last loaded board is shown.
  final bool fromCache;

  BoardLoad copyWith({BoardModel? board}) =>
      BoardLoad(board: board ?? this.board, fromCache: fromCache);
}

/// The board and status calls contract.
abstract interface class BoardRepository {
  static BoardRepository? _instance;

  /// Returns the singleton [BoardRepository] based on [AppConfig.useMockBoard].
  static BoardRepository getInstance() => _instance ??= AppConfig.useMockBoard
      ? BoardMockRepo(
          store: MockStore.shared(),
          controls: MockControls.fromEnvironment(),
        )
      : BoardCachedRepo();

  /// Replaces the singleton for tests.
  static void setInstance(BoardRepository instance) {
    _instance = instance;
  }

  /// Loads the board. With no connection it falls back to the last copy.
  Future<BoardLoad> loadBoard(String teamId);

  /// One tap or one move. [version] is the version the person saw, so that two
  /// people changing the same task do not silently overwrite each other.
  Future<StatusChangeResult> changeStatus({
    required String taskId,
    required TaskStatus status,
    int? version,
  });
}

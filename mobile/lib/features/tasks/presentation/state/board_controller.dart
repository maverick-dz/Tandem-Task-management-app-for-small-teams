import 'dart:async';

import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/state/load_cubit.dart';
import 'package:tandem/core/state/load_state.dart';
import 'package:tandem/features/tasks/data/board_repository.dart';
import 'package:tandem/features/tasks/data/models/board_models.dart';
import 'package:tandem/features/tasks/presentation/state/board_columns.dart';

enum MoveResult { moved, notAllowed, conflict, failed }

/// What happened to a move, and the error behind a failure.
class MoveOutcome {
  const MoveOutcome(this.result, {this.error, this.change});

  final MoveResult result;
  final ApiError? error;

  /// The server's answer, for the "done" stamp (its time).
  final StatusChangeResult? change;
}

/// The board of one team. A move is shown at once and taken back if the
/// server refuses it.
class BoardCubit extends LoadCubit<BoardLoad> {
  BoardCubit({required BoardRepository repository, required this.teamId})
    : _repository = repository {
    unawaited(load());
  }

  final BoardRepository _repository;
  final String teamId;

  @override
  Future<BoardLoad> fetch() => _repository.loadBoard(teamId);

  Future<void> refresh() => load();

  Future<MoveOutcome> move({
    required String cardId,
    required TaskStatus to,
    required String currentUserId,
  }) async {
    final current = state.value;
    final card = current?.board.cardById(cardId);
    if (current == null || card == null) {
      return const MoveOutcome(MoveResult.failed);
    }
    if (!canMoveCard(card, currentUserId)) {
      return const MoveOutcome(MoveResult.notAllowed);
    }
    if (card.status == to) return const MoveOutcome(MoveResult.moved);

    emit(
      LoadState<BoardLoad>.data(
        current.copyWith(board: moveCard(current.board, cardId, to)),
      ),
    );
    try {
      final change = await _repository.changeStatus(
        taskId: cardId,
        status: to,
        version: card.version,
      );
      if (isClosed) return MoveOutcome(MoveResult.moved, change: change);
      final latest = state.value ?? current;
      emit(
        LoadState<BoardLoad>.data(
          latest.copyWith(board: applyResult(latest.board, change)),
        ),
      );
      return MoveOutcome(MoveResult.moved, change: change);
    } on ApiError catch (error) {
      if (isClosed) return MoveOutcome(MoveResult.failed, error: error);
      emit(LoadState<BoardLoad>.data(current)); // take the move back
      if (error.kind == ApiErrorKind.taskConflict) {
        await refresh(); // someone else changed it first: show their version
        return MoveOutcome(MoveResult.conflict, error: error);
      }
      return MoveOutcome(MoveResult.failed, error: error);
    }
  }
}

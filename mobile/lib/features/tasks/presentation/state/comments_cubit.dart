import 'dart:async';

import 'package:tandem/core/state/load_cubit.dart';
import 'package:tandem/core/state/load_state.dart';
import 'package:tandem/features/tasks/data/comments_repository.dart';
import 'package:tandem/features/tasks/data/models/comment_view_model.dart';

class CommentsCubit extends LoadCubit<List<CommentView>> {
  CommentsCubit({required CommentsRepository repository, required this.taskId})
      : _repository = repository {
    unawaited(load());
  }

  final CommentsRepository _repository;
  final String taskId;

  @override
  Future<List<CommentView>> fetch() => _repository.listComments(taskId);

  Future<void> add(String body) async {
    final created = await _repository.createComment(taskId, body);
    if (isClosed) return;
    final current = state.value ?? const <CommentView>[];
    emit(LoadState<List<CommentView>>.data(<CommentView>[...current, created]));
  }

  Future<void> update(String commentId, String body) async {
    final updated = await _repository.updateComment(commentId, body);
    if (isClosed) return;
    final current = state.value ?? const <CommentView>[];
    emit(LoadState<List<CommentView>>.data(<CommentView>[
      for (final comment in current)
        if (comment.id == commentId) updated else comment,
    ]));
  }

  Future<void> delete(String commentId) async {
    await _repository.deleteComment(commentId);
    if (isClosed) return;
    final current = state.value ?? const <CommentView>[];
    emit(LoadState<List<CommentView>>.data(
      current.where((comment) => comment.id != commentId).toList(),
    ));
  }
}

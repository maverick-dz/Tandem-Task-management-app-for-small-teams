import 'package:tandem/features/tasks/data/models/comment_view_model.dart';

abstract interface class CommentsRepository {
  Future<List<CommentView>> listComments(String taskId);
  Future<CommentView> createComment(String taskId, String body);
  Future<CommentView> updateComment(String commentId, String body);
  Future<void> deleteComment(String commentId);
}

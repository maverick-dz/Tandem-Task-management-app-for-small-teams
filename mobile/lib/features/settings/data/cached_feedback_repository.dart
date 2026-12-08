import 'package:tandem/features/settings/data/api_feedback_repository.dart';
import 'package:tandem/features/settings/data/feedback_repository.dart';

/// Write-through [FeedbackRepository] delegating to [FeedbackApiRepo].
class FeedbackCachedRepo implements FeedbackRepository {
  FeedbackCachedRepo({FeedbackApiRepo? api}) : _api = api ?? FeedbackApiRepo();

  final FeedbackApiRepo _api;

  @override
  Future<void> send({required FeedbackKind kind, required String message}) =>
      _api.send(kind: kind, message: message);
}

import 'package:tandem/core/config/app_config.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/features/settings/data/cached_feedback_repository.dart';
import 'package:tandem/features/settings/data/mock_feedback_repository.dart';

enum FeedbackKind {
  problem('problem'),
  idea('idea'),
  other('other');

  const FeedbackKind(this.apiValue);

  final String apiValue;
}

abstract interface class FeedbackRepository {
  static FeedbackRepository? _instance;

  /// Returns the singleton [FeedbackRepository] based on
  /// [AppConfig.useMockFeedback].
  static FeedbackRepository getInstance() =>
      _instance ??= AppConfig.useMockFeedback
      ? FeedbackMockRepo(controls: MockControls.fromEnvironment())
      : FeedbackCachedRepo();

  /// Replaces the singleton for tests.
  static void setInstance(FeedbackRepository instance) {
    _instance = instance;
  }

  Future<void> send({required FeedbackKind kind, required String message});
}

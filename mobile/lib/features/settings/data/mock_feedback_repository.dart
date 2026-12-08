import 'package:tandem/core/domain/validation/field_validators.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/mock_errors.dart';
import 'package:tandem/features/settings/data/feedback_repository.dart';

/// In-memory [FeedbackRepository] for offline/mock mode.
class FeedbackMockRepo implements FeedbackRepository {
  FeedbackMockRepo({required MockControls controls})
    : _controls = controls; // ignore: prefer_initializing_formals

  final MockControls _controls;

  @override
  Future<void> send({
    required FeedbackKind kind,
    required String message,
  }) async {
    await _controls.simulate();
    if (message.trim().isEmpty || message.trim().length > 2000) {
      throw mockValidationError('message');
    }
    if (validateTeamName(message) != null && message.trim().isEmpty) {
      throw mockValidationError('message');
    }
  }
}

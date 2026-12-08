import 'package:dio/dio.dart';
import 'package:tandem/core/network/api_client.dart';
import 'package:tandem/features/settings/data/feedback_repository.dart';

/// Remote-only [FeedbackRepository] backed by the FastAPI backend via [Dio].
class FeedbackApiRepo implements FeedbackRepository {
  FeedbackApiRepo({Dio? dio}) : _dio = dio ?? ApiClient.getInstance().dio;

  final Dio _dio;

  @override
  Future<void> send({required FeedbackKind kind, required String message}) =>
      guardApi(
        () => _dio.post<void>(
          '/feedback',
          data: <String, String>{
            'kind': kind.apiValue,
            'message': message.trim(),
          },
        ),
      );
}

import 'package:dio/dio.dart';
import 'package:tandem/core/data/dto/notification_dto.dart';
import 'package:tandem/core/data/dto/team_dto.dart';
import 'package:tandem/core/domain/models/alert_view_model.dart';
import 'package:tandem/core/network/api_client.dart';
import 'package:tandem/features/notifications/data/alerts_repository.dart';

/// Remote-only [AlertsRepository] backed by the FastAPI backend via [Dio].
class AlertsApiRepo implements AlertsRepository {
  AlertsApiRepo({Dio? dio}) : _dio = dio ?? ApiClient.getInstance().dio;

  final Dio _dio;

  @override
  Future<List<AlertView>> listAlerts({required String userId}) async {
    final response = await guardApi(
      () => _dio.get<List<dynamic>>('/notifications'),
    );
    final list = response.data ?? const <dynamic>[];
    return <AlertView>[
      for (final item in list)
        if (item is Map<String, dynamic>)
          NotificationDto.fromJson(item).toDomain(),
    ];
  }

  @override
  Future<void> markRead({
    required String userId,
    required String alertId,
  }) => guardApi(() => _dio.post<void>('/notifications/$alertId/read'));

  @override
  Future<void> markAllRead({required String userId}) =>
      guardApi(() => _dio.post<void>('/notifications/read-all'));

  @override
  Future<Set<String>> listMyTeamIds({required String userId}) async {
    final response = await guardApi(
      () => _dio.get<List<dynamic>>('/teams'),
    );
    final list = response.data ?? const <dynamic>[];
    final ids = <String>{};
    for (final item in list) {
      if (item is Map<String, dynamic>) {
        final dto = TeamDto.fromJson(item);
        if (dto.isActive && dto.id.isNotEmpty) ids.add(dto.id);
      }
    }
    return ids;
  }
}

import '../../../dev_preview/api_client.dart';
import 'dashboard_models.dart';
import 'dashboard_repository.dart';

/// Dashboard summary loaded from the temporary FastAPI backend.
class ApiDashboardRepository implements DashboardRepository {
  ApiDashboardRepository({required this.client});

  final TandemApiClient client;

  @override
  Future<DashboardSummary> getSummary() async {
    final json = Map<String, dynamic>.from(
      await client.get('/api/v1/progress/dashboard') as Map,
    );
    final dueNext = (json['due_next'] as List<dynamic>? ?? const [])
        .map((item) => Map<String, dynamic>.from(item as Map))
        .map((item) => DashboardTaskPreview(
              title: (item['title'] ?? '').toString(),
              assigneeName: (item['assignee_name'] ?? '').toString(),
              dueAt: DateTime.parse(item['due_at'].toString()).toLocal(),
              isOverdue: item['is_overdue'] == true,
            ))
        .toList(growable: false);
    final members = (json['members'] as List<dynamic>? ?? const [])
        .map((item) => Map<String, dynamic>.from(item as Map))
        .map((item) => DashboardMemberSummary(
              name: (item['name'] ?? '').toString(),
              openTasks: (item['open_tasks'] as num? ?? 0).toInt(),
            ))
        .toList(growable: false);

    return DashboardSummary(
      teamName: (json['team_name'] ?? '').toString(),
      completedTasks: (json['completed_tasks'] as num? ?? 0).toInt(),
      totalTasks: (json['total_tasks'] as num? ?? 0).toInt(),
      overdueTasks: (json['overdue_tasks'] as num? ?? 0).toInt(),
      dueNext: dueNext,
      members: members,
    );
  }
}

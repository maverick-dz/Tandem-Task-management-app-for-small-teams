import 'dashboard_models.dart';
import 'dashboard_repository.dart';

class DemoDashboardRepository implements DashboardRepository {
  @override
  Future<DashboardSummary> getSummary() async {
    final now = DateTime.now();
    DateTime day(int offset) => DateTime(now.year, now.month, now.day + offset, 17);
    return DashboardSummary(
      teamName: 'Studio 4 Capstone',
      completedTasks: 12,
      totalTasks: 20,
      overdueTasks: 1,
      dueNext: [
        DashboardTaskPreview(title: 'Book the presentation room', assigneeName: 'Lina', dueAt: day(1)),
        DashboardTaskPreview(title: 'Literature review summary', assigneeName: 'Omar', dueAt: day(3)),
        DashboardTaskPreview(title: 'Budget sheet', assigneeName: 'Yacine', dueAt: day(4)),
      ],
      members: const [
        DashboardMemberSummary(name: 'Lina', openTasks: 2),
        DashboardMemberSummary(name: 'Omar', openTasks: 1),
        DashboardMemberSummary(name: 'Sara', openTasks: 3),
        DashboardMemberSummary(name: 'Yacine', openTasks: 2),
      ],
    );
  }
}

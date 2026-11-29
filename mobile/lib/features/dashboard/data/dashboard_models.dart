class DashboardTaskPreview {
  const DashboardTaskPreview({required this.title, required this.assigneeName, required this.dueAt, this.isOverdue = false});

  final String title;
  final String assigneeName;
  final DateTime dueAt;
  final bool isOverdue;
}

class DashboardMemberSummary {
  const DashboardMemberSummary({required this.name, required this.openTasks});

  final String name;
  final int openTasks;
}

class DashboardSummary {
  const DashboardSummary({
    required this.teamName,
    required this.completedTasks,
    required this.totalTasks,
    required this.overdueTasks,
    required this.dueNext,
    required this.members,
  });

  final String teamName;
  final int completedTasks;
  final int totalTasks;
  final int overdueTasks;
  final List<DashboardTaskPreview> dueNext;
  final List<DashboardMemberSummary> members;
}

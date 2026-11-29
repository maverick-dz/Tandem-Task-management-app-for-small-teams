import 'package:flutter/material.dart';

import '../../../tasks/data/models/task_model.dart';
import '../../../tasks/data/task_repository.dart';
import '../../../tasks/presentation/widgets/task_ui.dart';
import 'member_progress_tasks_screen.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({
    super.key,
    required this.repository,
    this.onTabSelected,
  });

  final TaskRepository repository;
  final ValueChanged<int>? onTabSelected;

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  bool _thisWeek = true;
  late Future<List<TaskModel>> _tasksFuture;

  @override
  void initState() {
    super.initState();
    _tasksFuture = widget.repository.getTasks();
  }

  List<TaskModel> _visibleTasks(List<TaskModel> tasks) {
    if (!_thisWeek) return tasks;
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    final nextMonday = monday.add(const Duration(days: 7));
    return tasks.where((task) {
      final due = DateTime(task.dueAt.year, task.dueAt.month, task.dueAt.day);
      return !due.isBefore(monday) && due.isBefore(nextMonday);
    }).toList();
  }

  Future<void> _openMember(String memberId, String memberName) async {
    await Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (_) => MemberProgressTasksScreen(
        repository: widget.repository,
        initialMemberId: memberId,
        initialMemberName: memberName,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TandemColors.background,
      appBar: AppBar(
        backgroundColor: TandemColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 20,
        title: const Text(
          'Progress',
          style: TextStyle(
            color: TandemColors.ink,
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
      ),
      body: FutureBuilder<List<TaskModel>>(
        future: _tasksFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: TandemColors.green),
            );
          }
          if (snapshot.hasError) {
            return Center(
              child: TextButton(
                onPressed: () => setState(() {
                  _tasksFuture = widget.repository.getTasks();
                }),
                child: const Text('Could not load progress. Retry'),
              ),
            );
          }

          final allTasks = snapshot.data ?? const <TaskModel>[];
          final tasks = _visibleTasks(allTasks);
          final done = tasks.where((t) => t.status == TaskStatus.done).length;
          final inProgress =
              tasks.where((t) => t.status == TaskStatus.inProgress).length;
          final todo = tasks.where((t) => t.status == TaskStatus.todo).length;
          final ratio = tasks.isEmpty ? 0.0 : done / tasks.length;
          final memberIds = <String>['lina', 'omar', 'sara', 'yacine'];
          final memberNames = <String>['Lina', 'Omar', 'Sara', 'Yacine'];

          return RefreshIndicator(
            color: TandemColors.green,
            onRefresh: () async => setState(() {
              _tasksFuture = widget.repository.getTasks();
            }),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 5, 16, 20),
              children: [
                Row(
                  children: [
                    ChoicePill(
                      label: 'This week',
                      selected: _thisWeek,
                      onTap: () => setState(() => _thisWeek = true),
                    ),
                    const SizedBox(width: 7),
                    ChoicePill(
                      label: 'All tasks',
                      selected: !_thisWeek,
                      onTap: () => setState(() => _thisWeek = false),
                    ),
                  ],
                ),
                const SizedBox(height: 13),
                TandemPanel(
                  padding: const EdgeInsets.all(13),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '$done',
                            style: const TextStyle(
                              color: TandemColors.ink,
                              fontSize: 29,
                              height: 1,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 3),
                            child: Text(
                              'of ${tasks.length} tasks done',
                              style: const TextStyle(
                                color: TandemColors.muted,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 8,
                          backgroundColor: TandemColors.greenPale,
                          color: TandemColors.green,
                        ),
                      ),
                      const SizedBox(height: 11),
                      Wrap(
                        spacing: 10,
                        runSpacing: 7,
                        children: [
                          _LegendItem(color: TandemColors.green, label: '$done done'),
                          _LegendItem(
                            color: TandemColors.greenLight,
                            label: '$inProgress in progress',
                          ),
                          _LegendItem(
                            color: const Color(0xFFD9EEE3),
                            label: '$todo to do',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 17),
                const SectionLabel('By person'),
                const SizedBox(height: 10),
                ...List.generate(memberIds.length, (index) {
                  final id = memberIds[index];
                  final name = memberNames[index];
                  final memberTasks = tasks.where((task) => task.assigneeId == id).toList();
                  final memberDone = memberTasks
                      .where((task) => task.status == TaskStatus.done)
                      .length;
                  final memberRatio =
                      memberTasks.isEmpty ? 0.0 : memberDone / memberTasks.length;
                  return InkWell(
                    onTap: () => _openMember(id, name),
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      child: Row(
                        children: [
                          MemberAvatar(name: name, size: 29),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      name,
                                      style: const TextStyle(
                                        color: TandemColors.ink,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      '$memberDone of ${memberTasks.length}',
                                      style: const TextStyle(
                                        color: TandemColors.muted,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(20),
                                  child: LinearProgressIndicator(
                                    value: memberRatio,
                                    minHeight: 7,
                                    backgroundColor: TandemColors.greenPale,
                                    color: TandemColors.green,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 5),
                          const Icon(
                            Icons.chevron_right,
                            size: 19,
                            color: TandemColors.muted,
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: _ProgressNavigation(
        selectedIndex: 2,
        onSelected: widget.onTabSelected,
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(color: TandemColors.ink, fontSize: 10)),
        ],
      );
}

class _ProgressNavigation extends StatelessWidget {
  const _ProgressNavigation({required this.selectedIndex, this.onSelected});
  final int selectedIndex;
  final ValueChanged<int>? onSelected;

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.home_outlined, 'Home'),
      (Icons.format_list_bulleted, 'Tasks'),
      (Icons.bar_chart_outlined, 'Progress'),
      (Icons.people_outline, 'Team'),
    ];
    return Container(
      decoration: const BoxDecoration(
        color: TandemColors.greenPale,
        border: Border(top: BorderSide(color: TandemColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(7, 6, 7, 7),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: InkWell(
                  onTap: onSelected == null ? null : () => onSelected!(i),
                  borderRadius: BorderRadius.circular(12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: selectedIndex == i ? TandemColors.greenLight : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Icon(
                          items[i].$1,
                          size: 18,
                          color: selectedIndex == i ? TandemColors.greenDark : TandemColors.muted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        items[i].$2,
                        style: TextStyle(
                          fontSize: 9,
                          color: selectedIndex == i ? TandemColors.greenDark : TandemColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

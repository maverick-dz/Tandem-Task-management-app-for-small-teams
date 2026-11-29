import 'package:flutter/material.dart';

import '../../../tasks/data/models/task_model.dart';
import '../../../tasks/data/task_repository.dart';
import '../../../tasks/presentation/screens/task_detail_screen.dart';
import '../../../tasks/presentation/widgets/task_ui.dart';

class MemberProgressTasksScreen extends StatefulWidget {
  const MemberProgressTasksScreen({
    super.key,
    required this.repository,
    required this.initialMemberId,
    required this.initialMemberName,
  });

  final TaskRepository repository;
  final String initialMemberId;
  final String initialMemberName;

  @override
  State<MemberProgressTasksScreen> createState() => _MemberProgressTasksScreenState();
}

class _MemberProgressTasksScreenState extends State<MemberProgressTasksScreen> {
  static const _members = [
    (id: 'lina', name: 'Lina'),
    (id: 'omar', name: 'Omar'),
    (id: 'sara', name: 'Sara'),
    (id: 'yacine', name: 'Yacine'),
  ];

  String? _memberId;
  late String _memberName;
  late Future<List<TaskModel>> _tasksFuture;

  @override
  void initState() {
    super.initState();
    _memberId = widget.initialMemberId;
    _memberName = widget.initialMemberName;
    _tasksFuture = widget.repository.getTasks();
  }

  Future<void> _openTask(TaskModel task) async {
    await Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (_) => TaskDetailScreen(
        task: task,
        repository: widget.repository,
        currentUserId: 'sara',
      ),
    ));
    if (mounted) setState(() => _tasksFuture = widget.repository.getTasks());
  }

  Future<void> _setDone(TaskModel task, bool checked) async {
    await widget.repository.updateTask(
      task.copyWith(status: checked ? TaskStatus.done : TaskStatus.todo),
    );
    if (mounted) setState(() => _tasksFuture = widget.repository.getTasks());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TandemColors.background,
      appBar: AppBar(
        backgroundColor: TandemColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 18,
        title: const Text(
          'Tasks',
          style: TextStyle(color: TandemColors.ink, fontSize: 19, fontWeight: FontWeight.w800),
        ),
      ),
      body: FutureBuilder<List<TaskModel>>(
        future: _tasksFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: TandemColors.green));
          }
          if (snapshot.hasError) {
            return const Center(child: Text('Could not load member tasks.'));
          }
          final all = snapshot.data ?? const <TaskModel>[];
          final selected = _memberId == null
              ? all
              : all.where((task) => task.assigneeId == _memberId).toList();
          final doneCount = all.where((task) => task.status == TaskStatus.done).length;
          final inProgress = selected.where((task) => task.status == TaskStatus.inProgress).toList();
          final todo = selected.where((task) => task.status == TaskStatus.todo).toList();
          final completed = selected.where((task) => task.status == TaskStatus.done).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            children: [
              TandemPanel(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text('Team progress', style: TextStyle(color: TandemColors.ink, fontSize: 11)),
                        const Spacer(),
                        Text('$doneCount of ${all.length}', style: const TextStyle(color: TandemColors.muted, fontSize: 10)),
                      ],
                    ),
                    const SizedBox(height: 9),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: LinearProgressIndicator(
                        value: all.isEmpty ? 0 : doneCount / all.length,
                        minHeight: 7,
                        backgroundColor: TandemColors.greenPale,
                        color: TandemColors.green,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 11),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ChoicePill(
                    label: 'Everyone',
                    selected: _memberId == null,
                    onTap: () => setState(() {
                      _memberId = null;
                      _memberName = 'Everyone';
                    }),
                  ),
                  ..._members.map((member) => ChoicePill(
                        label: member.name,
                        selected: _memberId == member.id,
                        onTap: () => setState(() {
                          _memberId = member.id;
                          _memberName = member.name;
                        }),
                      )),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                _memberName,
                style: const TextStyle(color: TandemColors.ink, fontSize: 14, fontWeight: FontWeight.w800),
              ),
              if (inProgress.isNotEmpty) ...[
                const SizedBox(height: 9),
                const SectionLabel('In progress'),
                const SizedBox(height: 7),
                ...inProgress.map((task) => _ProgressTaskRow(
                      task: task,
                      onOpen: () => _openTask(task),
                      onChecked: (value) => _setDone(task, value),
                    )),
              ],
              if (todo.isNotEmpty) ...[
                const SizedBox(height: 10),
                const SectionLabel('To do'),
                const SizedBox(height: 7),
                ...todo.map((task) => _ProgressTaskRow(
                      task: task,
                      onOpen: () => _openTask(task),
                      onChecked: (value) => _setDone(task, value),
                    )),
              ],
              if (completed.isNotEmpty) ...[
                const SizedBox(height: 10),
                const SectionLabel('Done'),
                const SizedBox(height: 7),
                ...completed.map((task) => _ProgressTaskRow(
                      task: task,
                      onOpen: () => _openTask(task),
                      onChecked: (value) => _setDone(task, value),
                    )),
              ],
              if (selected.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 45),
                  child: Text('No tasks for this member yet.', textAlign: TextAlign.center, style: TextStyle(color: TandemColors.muted)),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _ProgressTaskRow extends StatelessWidget {
  const _ProgressTaskRow({required this.task, required this.onOpen, required this.onChecked});
  final TaskModel task;
  final VoidCallback onOpen;
  final ValueChanged<bool> onChecked;

  @override
  Widget build(BuildContext context) {
    final done = task.status == TaskStatus.done;
    final overdue = !done && task.dueAt.isBefore(DateTime.now());
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Material(
        color: overdue ? TandemColors.overdue : TandemColors.surface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onOpen,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 9),
            decoration: BoxDecoration(border: Border.all(color: TandemColors.border), borderRadius: BorderRadius.circular(12)),
            child: Row(
              children: [
                Checkbox(
                  value: done,
                  onChanged: (value) => onChecked(value ?? false),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                  activeColor: TandemColors.greenLight,
                  checkColor: TandemColors.greenDark,
                  side: const BorderSide(color: TandemColors.muted),
                ),
                const SizedBox(width: 5),
                MemberAvatar(name: task.assigneeName, size: 25),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    task.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: TandemColors.ink, fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 7),
                Text(shortDate(task.dueAt), style: const TextStyle(color: TandemColors.muted, fontSize: 10)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

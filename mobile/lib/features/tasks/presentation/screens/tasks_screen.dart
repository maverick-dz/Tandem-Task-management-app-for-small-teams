import 'package:flutter/material.dart';

import '../../data/models/task_model.dart';
import '../../data/task_repository.dart';
import '../widgets/task_ui.dart';
import 'task_detail_screen.dart';
import 'task_form_screen.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({
    super.key,
    required this.repository,
    required this.currentUserId,
    this.onTabSelected,
    this.memberView = false,
    this.showMemberViewPreview = false,
  });

  final TaskRepository repository;
  final String currentUserId;
  final ValueChanged<int>? onTabSelected;
  final bool memberView;
  final bool showMemberViewPreview;

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  bool _showEveryone = false;
  late bool _memberView;
  late Future<List<TaskModel>> _tasksFuture;

  @override
  void initState() {
    super.initState();
    _memberView = widget.memberView;
    _loadTasks();
  }

  void _loadTasks() {
    // Fetch once; the Mine / Everyone filter is applied locally.
    _tasksFuture = widget.repository.getTasks();
  }

  Future<void> _openNewTask() async {
    await Navigator.of(context).push<TaskModel>(
      MaterialPageRoute(
        builder: (_) => TaskFormScreen(
          repository: widget.repository,
          currentUserId: widget.currentUserId,
        ),
      ),
    );
    if (mounted) setState(_loadTasks);
  }

  Future<void> _openTask(TaskModel task) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => TaskDetailScreen(
          task: task,
          repository: widget.repository,
          currentUserId: widget.currentUserId,
          memberView: _memberView,
          onTaskChanged: () {
            if (mounted) setState(_loadTasks);
          },
        ),
      ),
    );
    if (mounted) setState(_loadTasks);
  }

  Future<void> _setDone(TaskModel task, bool checked) async {
    await widget.repository.updateTask(
      task.copyWith(status: checked ? TaskStatus.done : TaskStatus.todo),
    );
    if (mounted) setState(_loadTasks);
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
        title: Text(_memberView ? 'My tasks' : 'Tasks', style: const TextStyle(color: TandemColors.ink, fontWeight: FontWeight.w800, fontSize: 20)),
        actions: [
          if (widget.showMemberViewPreview) PopupMenuButton<String>(
            icon: const Icon(Icons.more_horiz, color: TandemColors.ink),
            color: TandemColors.surface,
            onSelected: (value) => setState(() {
              _memberView = value == 'member';
              _showEveryone = false;
            }),
            itemBuilder: (_) => [
              if (!_memberView) const PopupMenuItem(value: 'member', child: Text('Preview Member view')),
              if (_memberView) const PopupMenuItem(value: 'manager', child: Text('Back to manager view')),
            ],
          ),
        ],
      ),
      body: FutureBuilder<List<TaskModel>>(
        future: _tasksFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: TandemColors.green));
          }
          if (snapshot.hasError) {
            return _ErrorState(message: 'Could not load tasks.', onRetry: () => setState(_loadTasks));
          }
          final teamTasks = snapshot.data ?? const <TaskModel>[];
          final tasks = !_memberView && _showEveryone
              ? teamTasks
              : teamTasks.where((task) => task.assigneeId == widget.currentUserId).toList();
          return RefreshIndicator(
            color: TandemColors.green,
            onRefresh: () async => setState(_loadTasks),
            child: tasks.isEmpty
                ? _EmptyTasksView(
                    showEveryone: _memberView ? false : _showEveryone,
                    memberView: _memberView,
                    onFilterChanged: (value) => setState(() => _showEveryone = value),
                    onNewTask: _openNewTask,
                  )
                : _TasksListContent(
                    tasks: tasks,
                    teamTasks: teamTasks,
                    showEveryone: _memberView ? false : _showEveryone,
                    memberView: _memberView,
                    onFilterChanged: (value) => setState(() => _showEveryone = value),
                    onNewTask: _openNewTask,
                    onOpenTask: _openTask,
                    onDoneChanged: _setDone,
                  ),
          );
        },
      ),
      bottomNavigationBar: _TasksBottomNavigation(
        selectedIndex: 1,
        onSelected: widget.onTabSelected,
      ),
    );
  }
}

class _TasksListContent extends StatelessWidget {
  const _TasksListContent({
    required this.tasks,
    required this.teamTasks,
    required this.showEveryone,
    required this.memberView,
    required this.onFilterChanged,
    required this.onNewTask,
    required this.onOpenTask,
    required this.onDoneChanged,
  });

  final List<TaskModel> tasks;
  final List<TaskModel> teamTasks;
  final bool showEveryone;
  final bool memberView;
  final ValueChanged<bool> onFilterChanged;
  final VoidCallback onNewTask;
  final ValueChanged<TaskModel> onOpenTask;
  final Future<void> Function(TaskModel, bool) onDoneChanged;

  @override
  Widget build(BuildContext context) {
    final done = teamTasks.where((task) => task.status == TaskStatus.done).length;
    final inProgress = tasks.where((task) => task.status == TaskStatus.inProgress).toList();
    final todo = tasks.where((task) => task.status == TaskStatus.todo).toList();
    final completed = tasks.where((task) => task.status == TaskStatus.done).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 18),
      children: [
        TandemPanel(
          padding: const EdgeInsets.all(13),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Text('Team progress', style: TextStyle(fontSize: 12, color: TandemColors.ink)),
              const Spacer(),
              Text('$done of ${teamTasks.length}', style: const TextStyle(fontSize: 11, color: TandemColors.muted)),
            ]),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                value: teamTasks.isEmpty ? 0 : done / teamTasks.length,
                minHeight: 7,
                backgroundColor: TandemColors.greenPale,
                color: TandemColors.green,
              ),
            ),
          ]),
        ),
        const SizedBox(height: 13),
        if (!memberView)
          Row(children: [
            ChoicePill(label: 'Mine', selected: !showEveryone, onTap: () => onFilterChanged(false)),
            const SizedBox(width: 7),
            ChoicePill(label: 'Everyone', selected: showEveryone, onTap: () => onFilterChanged(true)),
          ]),
        const SizedBox(height: 17),
        if (inProgress.isNotEmpty) ...[
          const SectionLabel('In progress'),
          const SizedBox(height: 8),
          ...inProgress.map((task) => _TaskRow(task: task, onTap: () => onOpenTask(task), onDoneChanged: (v) => onDoneChanged(task, v))),
          const SizedBox(height: 13),
        ],
        if (todo.isNotEmpty) ...[
          const SectionLabel('To do'),
          const SizedBox(height: 8),
          ...todo.map((task) => _TaskRow(task: task, onTap: () => onOpenTask(task), onDoneChanged: (v) => onDoneChanged(task, v))),
          const SizedBox(height: 13),
        ],
        if (completed.isNotEmpty) ...[
          const SectionLabel('Done'),
          const SizedBox(height: 8),
          ...completed.map((task) => _TaskRow(task: task, onTap: () => onOpenTask(task), onDoneChanged: (v) => onDoneChanged(task, v))),
        ],
        const SizedBox(height: 10),
        if (!memberView)
          Align(
            alignment: Alignment.centerRight,
            child: PrimaryActionButton(label: 'New task', icon: Icons.add, onPressed: onNewTask),
          ),
      ],
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({required this.task, required this.onTap, required this.onDoneChanged});

  final TaskModel task;
  final VoidCallback onTap;
  final ValueChanged<bool> onDoneChanged;

  @override
  Widget build(BuildContext context) {
    final isDone = task.status == TaskStatus.done;
    final overdue = !isDone && task.dueAt.isBefore(DateTime.now());
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Material(
        color: overdue ? TandemColors.overdue : TandemColors.surface,
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(13),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(13), border: Border.all(color: TandemColors.border)),
            child: Row(children: [
              SizedBox(
                width: 28,
                height: 28,
                child: Checkbox(
                  value: isDone,
                  onChanged: (value) => onDoneChanged(value ?? false),
                  activeColor: TandemColors.greenLight,
                  checkColor: TandemColors.greenDark,
                  side: const BorderSide(color: TandemColors.muted, width: 1),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
              const SizedBox(width: 8),
              MemberAvatar(name: task.assigneeName, size: 27),
              const SizedBox(width: 9),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(task.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: TandemColors.ink, decoration: isDone ? TextDecoration.lineThrough : null)),
                  const SizedBox(height: 3),
                  Text(task.assigneeName, style: const TextStyle(fontSize: 10, color: TandemColors.muted)),
                ]),
              ),
              Container(width: 1, height: 31, margin: const EdgeInsets.symmetric(horizontal: 9), color: TandemColors.border),
              SizedBox(
                width: 47,
                child: Text(isDone ? 'Done' : shortDate(task.dueAt), textAlign: TextAlign.center, style: TextStyle(fontSize: 10, color: overdue ? TandemColors.greenDark : TandemColors.ink, fontWeight: FontWeight.w600)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _EmptyTasksView extends StatelessWidget {
  const _EmptyTasksView({required this.showEveryone, required this.memberView, required this.onFilterChanged, required this.onNewTask});
  final bool showEveryone;
  final bool memberView;
  final ValueChanged<bool> onFilterChanged;
  final VoidCallback onNewTask;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        const SizedBox(height: 8),
        if (!memberView)
          Row(children: [
            ChoicePill(label: 'Mine', selected: !showEveryone, onTap: () => onFilterChanged(false)),
            const SizedBox(width: 7),
            ChoicePill(label: 'Everyone', selected: showEveryone, onTap: () => onFilterChanged(true)),
          ]),
        const SizedBox(height: 135),
        Center(
          child: Container(
            width: 230,
            height: 55,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: TandemColors.muted.withOpacity(.55), style: BorderStyle.solid),
            ),
            child: Row(children: [
              Container(width: 23, height: 23, decoration: BoxDecoration(border: Border.all(color: TandemColors.muted), borderRadius: BorderRadius.circular(6))),
              const SizedBox(width: 9),
              Container(width: 25, height: 25, decoration: const BoxDecoration(color: TandemColors.greenPale, shape: BoxShape.circle)),
              const SizedBox(width: 10),
              Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Container(height: 7, decoration: BoxDecoration(color: TandemColors.greenPale, borderRadius: BorderRadius.circular(8))),
                const SizedBox(height: 5),
                Align(alignment: Alignment.centerLeft, child: Container(width: 52, height: 7, decoration: BoxDecoration(color: TandemColors.greenPale, borderRadius: BorderRadius.circular(8)))),
              ])),
            ]),
          ),
        ),
        const SizedBox(height: 10),
        const Text('Nothing assigned to you', textAlign: TextAlign.center, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: TandemColors.ink)),
        const SizedBox(height: 7),
        const Text('Tasks you own appear here with a date. Add one, or ask a teammate to assign you one.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, height: 1.5, color: TandemColors.muted)),
        const SizedBox(height: 16),
        if (!memberView)
          Center(child: SizedBox(width: 112, child: PrimaryActionButton(label: 'New task', onPressed: onNewTask))),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(message, style: const TextStyle(color: TandemColors.ink)),
          const SizedBox(height: 10),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ]),
      );
}

class _TasksBottomNavigation extends StatelessWidget {
  const _TasksBottomNavigation({required this.selectedIndex, this.onSelected});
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
      decoration: const BoxDecoration(color: TandemColors.greenPale, border: Border(top: BorderSide(color: TandemColors.border))),
      padding: const EdgeInsets.fromLTRB(7, 6, 7, 7),
      child: SafeArea(
        top: false,
        child: Row(children: [
          for (var i = 0; i < items.length; i++)
            Expanded(
              child: InkWell(
                onTap: onSelected == null ? null : () => onSelected!(i),
                borderRadius: BorderRadius.circular(12),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(color: selectedIndex == i ? TandemColors.greenLight : Colors.transparent, borderRadius: BorderRadius.circular(20)),
                    child: Icon(items[i].$1, size: 18, color: selectedIndex == i ? TandemColors.greenDark : TandemColors.muted),
                  ),
                  const SizedBox(height: 2),
                  Text(items[i].$2, style: TextStyle(fontSize: 9, fontWeight: selectedIndex == i ? FontWeight.w700 : FontWeight.w500, color: selectedIndex == i ? TandemColors.greenDark : TandemColors.muted)),
                ]),
              ),
            ),
        ]),
      ),
    );
  }
}

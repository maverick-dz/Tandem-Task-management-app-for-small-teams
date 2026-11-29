import 'package:flutter/material.dart';

import '../../data/models/task_model.dart';
import '../../data/task_repository.dart';
import '../widgets/task_ui.dart';
import 'task_form_screen.dart';

/// Task detail UI. Checklist and comments are included as local UI scaffolding;
/// keep them optional until the team ships the post-v1 API endpoints.
class TaskDetailScreen extends StatefulWidget {
  const TaskDetailScreen({
    super.key,
    required this.task,
    required this.repository,
    required this.currentUserId,
    this.onTaskChanged,
    this.memberView = false,
  });

  final TaskModel task;
  final TaskRepository repository;
  final String currentUserId;
  final VoidCallback? onTaskChanged;
  final bool memberView;

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  late TaskModel _task;
  final TextEditingController _commentController = TextEditingController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _task = widget.task;
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _saveTask(TaskModel updated) async {
    setState(() => _busy = true);
    try {
      final saved = await widget.repository.updateTask(updated);
      if (!mounted) return;
      setState(() => _task = saved);
      widget.onTaskChanged?.call();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not update task: $error')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _changeStatus(TaskStatus status) async {
    await _saveTask(_task.copyWith(status: status));
  }

  Future<void> _toggleChecklist(int index, bool value) async {
    final updated = [..._task.checklist];
    updated[index] = updated[index].copyWith(isDone: value);
    await _saveTask(_task.copyWith(checklist: updated));
  }

  Future<void> _addComment() async {
    final message = _commentController.text.trim();
    if (message.isEmpty) return;
    final comments = [..._task.comments, TaskComment(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      authorId: widget.currentUserId,
      authorName: 'You',
      message: message,
      createdAt: DateTime.now(),
    )];
    _commentController.clear();
    await _saveTask(_task.copyWith(comments: comments));
  }

  Future<void> _editTask() async {
    final result = await Navigator.of(context).push<TaskModel>(MaterialPageRoute(
      builder: (_) => TaskFormScreen(
        repository: widget.repository,
        currentUserId: widget.currentUserId,
        initialTask: _task,
      ),
    ));
    if (result != null && mounted) {
      setState(() => _task = result);
      widget.onTaskChanged?.call();
    }
  }

  Future<void> _deleteTask() async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: TandemColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Delete this task?',
                style: TextStyle(
                  color: TandemColors.ink,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '“${_task.title}” will be removed from everyone in the team.',
                style: const TextStyle(
                  color: TandemColors.muted,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 17),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(sheetContext).pop(false),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: TandemColors.green,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(46),
                    elevation: 0,
                  ),
                  child: const Text('Keep task'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(sheetContext).pop(true),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: TandemColors.ink,
                    backgroundColor: TandemColors.surface,
                    side: const BorderSide(color: TandemColors.border),
                    minimumSize: const Size.fromHeight(44),
                  ),
                  child: const Text('Delete task'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed != true) return;
    await widget.repository.deleteTask(_task.id);
    if (mounted) Navigator.of(context).pop();
    widget.onTaskChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TandemColors.background,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(15, 8, 15, 6),
            child: Row(children: [
              _CircleAction(icon: Icons.chevron_left, onTap: () => Navigator.of(context).maybePop()),
              const Spacer(),
              if (!widget.memberView)
                PopupMenuButton<String>(
                  color: TandemColors.surface,
                  icon: const Icon(Icons.more_horiz, color: TandemColors.ink),
                  onSelected: (value) => value == 'edit' ? _editTask() : _deleteTask(),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit task')),
                    PopupMenuItem(value: 'delete', child: Text('Delete task')),
                  ],
                )
              else
                const SizedBox(width: 40),
            ]),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 5, 16, 18),
              children: [
                Text(_task.title, style: const TextStyle(fontSize: 21, height: 1.2, fontWeight: FontWeight.w800, color: TandemColors.ink)),
                if (_task.notes.isNotEmpty) ...[
                  const SizedBox(height: 7),
                  Text(_task.notes, style: const TextStyle(fontSize: 12, height: 1.4, color: TandemColors.muted)),
                ],
                const SizedBox(height: 13),
                TandemPanel(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      MemberAvatar(name: _task.assigneeName, size: 29),
                      const SizedBox(width: 11),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('Owner', style: TextStyle(fontSize: 10, color: TandemColors.muted)),
                        const SizedBox(height: 3),
                        Text('${_task.assigneeName}, assigned by ${_task.assignedBy}', style: const TextStyle(fontSize: 12, color: TandemColors.ink)),
                      ])),
                    ]),
                    const SizedBox(height: 13),
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Container(width: 29, height: 29, decoration: const BoxDecoration(color: TandemColors.greenPale, shape: BoxShape.circle), child: const Icon(Icons.calendar_today_outlined, size: 14, color: TandemColors.ink)),
                      const SizedBox(width: 11),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('Due', style: TextStyle(fontSize: 10, color: TandemColors.muted)),
                        const SizedBox(height: 3),
                        Text('${longDate(_task.dueAt)}, ${_task.dueAt.hour.toString().padLeft(2, '0')}:${_task.dueAt.minute.toString().padLeft(2, '0')}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: TandemColors.ink)),
                        const SizedBox(height: 3),
                        Text('Reminder ${_task.reminder.toLowerCase()}', style: const TextStyle(fontSize: 10, color: TandemColors.muted)),
                      ])),
                    ]),
                  ]),
                ),
                const SizedBox(height: 11),
                Wrap(spacing: 6, runSpacing: 6, children: TaskStatus.values.map((status) => ChoicePill(
                  label: taskStatusLabel(status),
                  selected: _task.status == status,
                  onTap: _busy ? () {} : () => _changeStatus(status),
                )).toList()),
                const SizedBox(height: 17),
                if (!widget.memberView && _task.checklist.isNotEmpty) ...[
                  const Text('Checklist', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: TandemColors.muted)),
                  const SizedBox(height: 5),
                  ...List.generate(_task.checklist.length, (index) {
                    final item = _task.checklist[index];
                    return InkWell(
                      onTap: () => _toggleChecklist(index, !item.isDone),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(children: [
                          Icon(item.isDone ? Icons.check : Icons.circle_outlined, size: 22, color: TandemColors.greenDark),
                          const SizedBox(width: 18),
                          Expanded(child: Text(item.title, style: const TextStyle(fontSize: 12, color: TandemColors.ink))),
                        ]),
                      ),
                    );
                  }),
                  const SizedBox(height: 7),
                ],
                if (!widget.memberView && _task.comments.isNotEmpty) ...[
                  const Text('Comments', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: TandemColors.muted)),
                  const SizedBox(height: 4),
                  ..._task.comments.map((comment) => _CommentRow(comment: comment)),
                ],
                if (!widget.memberView) ...[
                  const SizedBox(height: 8),
                  Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _commentController,
                      minLines: 1,
                      maxLines: 3,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: 'Write a comment',
                        hintStyle: const TextStyle(fontSize: 12, color: TandemColors.muted),
                        filled: true,
                        fillColor: TandemColors.surface,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: TandemColors.muted, width: .8)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: TandemColors.green)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Material(
                    color: TandemColors.surface,
                    shape: const CircleBorder(side: BorderSide(color: TandemColors.border)),
                    child: InkWell(onTap: _busy ? null : _addComment, customBorder: const CircleBorder(), child: const SizedBox(width: 40, height: 40, child: Icon(Icons.send_outlined, size: 18, color: TandemColors.ink))),
                  ),
                  ]),
                ],
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

class _CommentRow extends StatelessWidget {
  const _CommentRow({required this.comment});
  final TaskComment comment;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: TandemColors.border))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        MemberAvatar(name: comment.authorName, size: 27),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(comment.authorName, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: TandemColors.muted)),
            const SizedBox(width: 5),
            Text(commentTime(comment.createdAt), style: const TextStyle(fontSize: 9, color: TandemColors.muted)),
          ]),
          const SizedBox(height: 4),
          Text(comment.message, style: const TextStyle(fontSize: 12, color: TandemColors.ink)),
        ])),
      ]),
    );
  }
}

class _CircleAction extends StatelessWidget {
  const _CircleAction({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
        color: TandemColors.surface,
        shape: const CircleBorder(side: BorderSide(color: TandemColors.border)),
        child: InkWell(onTap: onTap, customBorder: const CircleBorder(), child: SizedBox(width: 40, height: 40, child: Icon(icon, color: TandemColors.ink))),
      );
}

import 'package:flutter/material.dart';

import '../../data/models/task_model.dart';
import '../../data/task_repository.dart';
import '../widgets/task_ui.dart';
import '../widgets/date_picker_sheet.dart';
import 'save_failed_screen.dart';

class TaskFormScreen extends StatefulWidget {
  const TaskFormScreen({
    super.key,
    required this.repository,
    required this.currentUserId,
    this.initialTask,
  });

  final TaskRepository repository;
  final String currentUserId;
  final TaskModel? initialTask;

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  static const _members = <({String id, String name})>[
    (id: 'lina', name: 'Lina'),
    (id: 'omar', name: 'Omar'),
    (id: 'sara', name: 'Sara'),
    (id: 'yacine', name: 'Yacine'),
  ];
  static const _reminders = ['On the day', '1 day before', '1 hour before'];

  late final TextEditingController _titleController;
  late final TextEditingController _notesController;
  String? _assigneeId;
  late String _assigneeName;
  bool _assigneeError = false;
  late DateTime _deadline;
  late String _reminder;
  bool _isSaving = false;

  bool get _isEditing => widget.initialTask != null;

  @override
  void initState() {
    super.initState();
    final task = widget.initialTask;
    _titleController = TextEditingController(text: task?.title ?? '');
    _notesController = TextEditingController(text: task?.notes ?? '');
    _assigneeId = task?.assigneeId ?? 'sara';
    _assigneeName = task?.assigneeName ?? 'Sara';
    _deadline = task?.dueAt ?? DateTime.now().add(const Duration(days: 5));
    _reminder = task?.reminder ?? '1 day before';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _selectPreset(int days) {
    final now = DateTime.now();
    setState(() => _deadline = DateTime(now.year, now.month, now.day + days, 17));
  }

  Future<void> _pickDate() async {
    final picked = await showTandemDatePickerSheet(
      context: context,
      initialDate: _deadline,
    );
    if (picked != null && mounted) setState(() => _deadline = picked);
  }

  void _toggleAssignee(String id, String name) {
    setState(() {
      if (_assigneeId == id) {
        _assigneeId = null;
        _assigneeName = '';
      } else {
        _assigneeId = id;
        _assigneeName = name;
      }
      _assigneeError = false;
    });
  }

  Future<void> _showSaveFailed(Object error) async {
    await Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (_) => SaveFailedScreen(
        message: 'Your task could not be saved. $error',
        onRetry: () {
          Navigator.of(context).pop();
          _save();
        },
        onKeepDraft: () => Navigator.of(context).pop(),
      ),
    ));
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter a task title.')));
      return;
    }
    if (_assigneeId == null || _assigneeId!.isEmpty) {
      setState(() => _assigneeError = true);
      return;
    }

    setState(() => _isSaving = true);
    try {
      final old = widget.initialTask;
      final draft = TaskModel(
        id: old?.id ?? 'draft',
        title: title,
        notes: _notesController.text.trim(),
        assigneeId: _assigneeId!,
        assigneeName: _assigneeName,
        assignedBy: old?.assignedBy ?? 'You',
        dueAt: _deadline,
        reminder: _reminder,
        status: old?.status ?? TaskStatus.todo,
        checklist: old?.checklist ?? const [],
        comments: old?.comments ?? const [],
      );
      final saved = old == null
          ? await widget.repository.createTask(draft)
          : await widget.repository.updateTask(draft);
      if (!mounted) return;
      Navigator.of(context).pop(saved);
    } catch (error) {
      if (!mounted) return;
      await _showSaveFailed(error);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TandemColors.background,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 9, 16, 8),
            child: Row(children: [
              _CircleIconButton(icon: Icons.close, onTap: () => Navigator.of(context).maybePop()),
              const Spacer(),
              Text(_isEditing ? 'Edit task' : 'New task', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: TandemColors.ink)),
              const Spacer(),
              const SizedBox(width: 42),
            ]),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(17, 10, 17, 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const _FieldLabel('Title'),
                const SizedBox(height: 6),
                TextField(
                  controller: _titleController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: _inputDecoration(hint: 'Task title'),
                ),
                const SizedBox(height: 15),
                const _FieldLabel('Notes'),
                const SizedBox(height: 6),
                TextField(
                  controller: _notesController,
                  minLines: 3,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: _inputDecoration(hint: 'Add notes or a link (optional)'),
                ),
                const SizedBox(height: 16),
                const _FieldLabel('Assign to'),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _members.map((member) => ChoicePill(
                    label: member.name,
                    selected: _assigneeId == member.id,
                    onTap: () => _toggleAssignee(member.id, member.name),
                    leading: MemberAvatar(name: member.name, size: 23),
                  )).toList(),
                ),
                if (_assigneeError) ...[
                  const SizedBox(height: 7),
                  const Text(
                    'Choose one teammate to own this task.',
                    style: TextStyle(color: Color(0xFFB64B42), fontSize: 11),
                  ),
                ],
                const SizedBox(height: 17),
                const _FieldLabel('Deadline'),
                const SizedBox(height: 7),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  ChoicePill(label: 'Today', selected: _isSameDay(_deadline, DateTime.now()), onTap: () => _selectPreset(0)),
                  ChoicePill(label: 'Tomorrow', selected: _isSameDay(_deadline, DateTime.now().add(const Duration(days: 1))), onTap: () => _selectPreset(1)),
                  ChoicePill(label: longDate(_deadline), selected: !_isSameDay(_deadline, DateTime.now()) && !_isSameDay(_deadline, DateTime.now().add(const Duration(days: 1))), onTap: _pickDate),
                  ChoicePill(label: 'Pick a date', selected: false, onTap: _pickDate),
                ]),
                const SizedBox(height: 17),
                const _FieldLabel('Remind me'),
                const SizedBox(height: 7),
                Wrap(spacing: 6, runSpacing: 6, children: _reminders.map((item) => ChoicePill(
                  label: item,
                  selected: _reminder == item,
                  onTap: () => setState(() => _reminder = item),
                )).toList()),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(17, 8, 17, 12),
            child: SizedBox(
              width: double.infinity,
              child: PrimaryActionButton(
                label: _isSaving ? 'Saving...' : (_isEditing ? 'Save changes' : 'Create task'),
                onPressed: _isSaving ? () {} : _save,
              ),
            ),
          ),
        ]),
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  InputDecoration _inputDecoration({required String hint}) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontSize: 12, color: TandemColors.muted),
        filled: true,
        fillColor: TandemColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: const BorderSide(color: TandemColors.muted, width: .8)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: const BorderSide(color: TandemColors.green, width: 1.3)),
      );
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(text, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: TandemColors.ink));
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
        color: TandemColors.surface,
        shape: const CircleBorder(side: BorderSide(color: TandemColors.border)),
        child: InkWell(onTap: onTap, customBorder: const CircleBorder(), child: SizedBox(width: 40, height: 40, child: Icon(icon, size: 19, color: TandemColors.ink))),
      );
}

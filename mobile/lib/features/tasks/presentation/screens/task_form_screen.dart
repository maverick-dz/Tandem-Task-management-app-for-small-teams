import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tandem/core/context/app_context.dart';
import 'package:tandem/core/data/task_store.dart';
import 'package:tandem/core/domain/enums/reminder_offset.dart';
import 'package:tandem/core/domain/models/task_view_model.dart';
import 'package:tandem/core/domain/models/team_member_view_model.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/network/error_messages.dart';
import 'package:tandem/core/permissions/permission.dart';
import 'package:tandem/core/router/navigation.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/storage/settings_cubit.dart';
import 'package:tandem/core/theme/app_colors.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';
import 'package:tandem/core/utils/date_text.dart';
import 'package:tandem/core/utils/task_labels.dart';
import 'package:tandem/core/widgets/app_button.dart';
import 'package:tandem/core/widgets/app_chip.dart';
import 'package:tandem/core/widgets/app_text_field.dart';
import 'package:tandem/core/widgets/avatar_initial.dart';
import 'package:tandem/core/widgets/info_banner.dart';
import 'package:tandem/features/tasks/presentation/widgets/date_picker_sheet.dart';
import 'package:tandem/features/tasks/presentation/widgets/delete_task_dialog.dart';

/// Screens 008 (New task), 024 (Edit task), 048 (No assignee),
/// and 060 (Save failed).
class TaskFormScreen extends StatefulWidget {
  const TaskFormScreen({super.key, this.taskId});

  final String? taskId;

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  final TextEditingController _title = TextEditingController();
  final TextEditingController _notes = TextEditingController();

  bool _initialized = false;
  String? _assigneeId;
  bool _titleError = false;
  bool _assigneeError = false;
  late DateTime _deadline;
  late ReminderOffset _reminder;
  bool _saving = false;
  String? _saveError;

  bool get _isEditing => widget.taskId != null;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _deadline = DateTime(now.year, now.month, now.day + 5, 17);
    _reminder = context.read<SettingsCubit>().state.defaultReminder;
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _initFromTask(TaskView? task) {
    if (_initialized) return;
    _initialized = true;
    if (task == null) return;
    _title.text = task.title;
    _notes.text = task.notes;
    _assigneeId = task.assigneeId;
    _deadline = task.deadline.toLocal();
    _reminder = task.reminderOffset;
  }

  void _goBack() {
    if (context.canGoBack()) {
      context.goBack<void>();
    } else {
      context.goTo<void>(RouteNames.tasks);
    }
  }

  void _selectPreset(int days) {
    final now = DateTime.now();
    setState(() {
      _deadline = DateTime(
        now.year,
        now.month,
        now.day + days,
        _deadline.hour,
        _deadline.minute,
      );
      _saveError = null;
    });
  }

  Future<void> _pickDate() async {
    final picked = await showTandemDatePickerSheet(
      context: context,
      initialDate: _deadline,
    );
    if (picked != null && mounted) {
      setState(() {
        _deadline = picked;
        _saveError = null;
      });
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_deadline),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked != null && mounted) {
      setState(() {
        _deadline = DateTime(
          _deadline.year,
          _deadline.month,
          _deadline.day,
          picked.hour,
          picked.minute,
        );
        _saveError = null;
      });
    }
  }

  Future<void> _save(TaskView? existing) async {
    final l10n = context.l10n;
    final title = _title.text.trim();
    final missingTitle = title.isEmpty;
    final missingAssignee = _assigneeId == null || _assigneeId!.isEmpty;
    if (missingTitle || missingAssignee) {
      setState(() {
        _titleError = missingTitle;
        _assigneeError = missingAssignee;
      });
      return;
    }

    final offline = context.readIsOffline();
    if (offline) {
      setState(() => _saveError = l10n.common_couldNotSave);
      return;
    }

    setState(() {
      _saving = true;
      _saveError = null;
    });

    try {
      final store = context.read<TaskStoreCubit>();
      if (existing == null) {
        await store.createTask(
          title: title,
          notes: _notes.text.trim(),
          assigneeId: _assigneeId!,
          deadline: _deadline.toUtc(),
          reminderOffset: _reminder,
        );
      } else {
        await store.updateTask(
          taskId: existing.id,
          title: title,
          notes: _notes.text.trim(),
          assigneeId: _assigneeId!,
          deadline: _deadline.toUtc(),
          reminderOffset: _reminder,
        );
      }
      if (mounted) _goBack();
    } on ApiError catch (error) {
      if (!mounted) return;
      setState(() => _saveError = apiErrorMessage(l10n, error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete(TaskView task) async {
    final confirmed = await showDeleteTaskDialog(
      context,
      taskTitle: task.title,
    );
    if (confirmed != true || !mounted) return;
    final store = context.read<TaskStoreCubit>();
    setState(() => _saving = true);
    try {
      await store.deleteTask(task.id);
      if (mounted) {
        await context.goTo<void>(RouteNames.tasks);
      }
    } on ApiError catch (error) {
      if (!mounted) return;
      setState(() => _saveError = apiErrorMessage(context.l10n, error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final type = context.type;
    final tasks =
        context.watch<TaskStoreCubit>().state.value ?? const <TaskView>[];
    final existing = widget.taskId == null
        ? null
        : tasks.where((t) => t.id == widget.taskId).firstOrNull;
    _initFromTask(existing);

    final members =
        context.watch<ActiveTeamMembersCubit>().state.value ??
        const <TeamMemberView>[];
    final canDelete = context.watchCan(Permission.deleteTask);
    final dates = DateText.fromArb(
      weekdaysShort: l10n.common_weekdaysShort,
      monthsShort: l10n.common_monthsShort,
    );

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final isToday = _isSameDay(_deadline, today);
    final isTomorrow = _isSameDay(_deadline, tomorrow);

    return Scaffold(
      backgroundColor: AppColors.paper,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: Align(
            alignment: AlignmentDirectional.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  SizedBox(
                    height: AppSpacing.minTap + AppSpacing.sm,
                    child: Row(
                      children: <Widget>[
                        Semantics(
                          button: true,
                          label: l10n.common_close,
                          excludeSemantics: true,
                          child: Material(
                            color: AppColors.light,
                            shape: const CircleBorder(
                              side: BorderSide(color: AppColors.rule),
                            ),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: _goBack,
                              child: const SizedBox(
                                width: AppSpacing.minTap,
                                height: AppSpacing.minTap,
                                child: Icon(Icons.close_rounded, size: 22),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(
                              _isEditing
                                  ? l10n.tasks_editTitle
                                  : l10n.tasks_newTask,
                              textAlign: TextAlign.center,
                              style: type.heading(type.lg),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.minTap),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      children: <Widget>[
                        AppTextField(
                          label: l10n.tasks_titleLabel,
                          controller: _title,
                          hint: l10n.tasks_titleHint,
                          textInputAction: TextInputAction.next,
                          errorText: _titleError
                              ? l10n.tasks_titleRequired
                              : null,
                          onChanged: (_) {
                            if (_titleError || _saveError != null) {
                              setState(() {
                                _titleError = false;
                                _saveError = null;
                              });
                            }
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppTextField(
                          label: l10n.tasks_notesLabel,
                          controller: _notes,
                          hint: l10n.tasks_notesHint,
                          minLines: 3,
                          maxLines: 4,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(l10n.tasks_assignTo, style: type.label()),
                        const SizedBox(height: AppSpacing.xs),
                        if (members.isEmpty)
                          Text(l10n.tasks_noMembers, style: type.caption())
                        else
                          Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xs,
                            children: <Widget>[
                              for (final member in members)
                                AppChoiceChip(
                                  label: member.fullName,
                                  selected: _assigneeId == member.userId,
                                  leading: AvatarInitial(
                                    initial: member.initial,
                                    tint: avatarTintForId(member.userId),
                                    size: 24,
                                  ),
                                  onTap: () => setState(() {
                                    _assigneeId = _assigneeId == member.userId
                                        ? null
                                        : member.userId;
                                    _assigneeError = false;
                                    _saveError = null;
                                  }),
                                ),
                            ],
                          ),
                        if (_assigneeError) ...<Widget>[
                          const SizedBox(height: AppSpacing.xs),
                          InfoBanner(
                            icon: Icons.person_outline_rounded,
                            text: l10n.tasks_assigneeRequired,
                          ),
                        ],
                        const SizedBox(height: AppSpacing.md),
                        Text(l10n.tasks_deadlineLabel, style: type.label()),
                        const SizedBox(height: AppSpacing.xs),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: <Widget>[
                            AppChoiceChip(
                              label: l10n.tasks_presetToday,
                              selected: isToday,
                              onTap: () => _selectPreset(0),
                            ),
                            AppChoiceChip(
                              label: l10n.tasks_presetTomorrow,
                              selected: isTomorrow,
                              onTap: () => _selectPreset(1),
                            ),
                            if (!isToday && !isTomorrow)
                              AppChoiceChip(
                                label: dates.short(_deadline),
                                selected: true,
                                onTap: _pickDate,
                              ),
                            AppChoiceChip(
                              label: l10n.tasks_pickADate,
                              selected: false,
                              onTap: _pickDate,
                            ),
                            AppChoiceChip(
                              label: dates.time(_deadline),
                              selected: true,
                              leading: const Icon(
                                Icons.schedule_rounded,
                                size: 20,
                              ),
                              onTap: _pickTime,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(l10n.tasks_remindMe, style: type.label()),
                        const SizedBox(height: AppSpacing.xs),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: <Widget>[
                            for (final offset in ReminderOffset.values)
                              AppChoiceChip(
                                label: reminderOffsetLabel(l10n, offset),
                                selected: _reminder == offset,
                                onTap: () => setState(() {
                                  _reminder = offset;
                                  _saveError = null;
                                }),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (_saveError != null) ...<Widget>[
                    const SizedBox(height: AppSpacing.sm),
                    InfoBanner(icon: Icons.wifi_off_rounded, text: _saveError!),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  AppButton(
                    label: _saveError != null
                        ? l10n.common_retry
                        : _isEditing
                        ? l10n.tasks_saveChanges
                        : l10n.tasks_createAction,
                    isLoading: _saving,
                    onPressed: _saving ? null : () => _save(existing),
                  ),
                  if (_isEditing && existing != null && canDelete)
                    Center(
                      child: AppLinkButton(
                        label: l10n.tasks_deleteAction,
                        onPressed: _saving ? null : () => _delete(existing),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

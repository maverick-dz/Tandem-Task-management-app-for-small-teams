import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/data/task_store.dart';
import 'package:tandem/core/domain/enums/task_status.dart';
import 'package:tandem/core/domain/models/task_view_model.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/network/connectivity.dart';
import 'package:tandem/core/network/error_messages.dart';
import 'package:tandem/core/permissions/can_provider.dart';
import 'package:tandem/core/permissions/permission.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/theme/app_colors.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';
import 'package:tandem/core/utils/date_text.dart';
import 'package:tandem/core/utils/task_labels.dart';
import 'package:tandem/core/widgets/app_button.dart';
import 'package:tandem/core/widgets/app_chip.dart';
import 'package:tandem/core/widgets/app_scaffold.dart';
import 'package:tandem/core/widgets/app_text.dart';
import 'package:tandem/core/widgets/avatar_initial.dart';
import 'package:tandem/core/widgets/info_banner.dart';
import 'package:tandem/core/widgets/loading_skeleton.dart';
import 'package:tandem/features/tasks/presentation/widgets/change_status_sheet.dart';
import 'package:tandem/features/tasks/presentation/widgets/delete_task_dialog.dart';
import 'package:tandem/features/tasks/presentation/widgets/task_completed_sheet.dart';

/// Screens 023 (Task detail) and 058 (Task detail, Member view).
///
/// Version 1 shows only the status buttons, owner, deadline and reminder
/// (comments, checklists and attachments are after v1).
class TaskDetailScreen extends ConsumerStatefulWidget {
  const TaskDetailScreen({required this.taskId, super.key});

  final String taskId;

  @override
  ConsumerState<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends ConsumerState<TaskDetailScreen> {
  bool _busy = false;

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(RouteNames.tasks);
    }
  }

  Future<void> _changeStatus(
    TaskView task,
    TaskStatus status,
    String currentUserName,
  ) async {
    if (_busy || task.status == status) return;
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final previous = task.status;
    final store = ref.read(taskStoreProvider.notifier);

    setState(() => _busy = true);
    try {
      final updated = await store.setStatus(task.id, status);
      if (!mounted) return;
      if (status == TaskStatus.done) {
        final all = ref.read(taskStoreProvider).value ?? const <TaskView>[];
        final done = all.where((t) => t.isDone).length;
        final undo = await showTaskCompletedSheet(
          context,
          taskTitle: task.title,
          personName: currentUserName,
          completedAt: updated.completedAt ?? DateTime.now(),
          done: done,
          total: all.length,
        );
        if (undo == true && mounted) {
          await store.setStatus(task.id, previous);
        }
      }
    } on ApiError catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(apiErrorMessage(l10n, error))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openStatusSheet(TaskView task, String currentUserName) async {
    final chosen = await showChangeStatusSheet(context, current: task.status);
    if (chosen == null || !mounted) return;
    await _changeStatus(task, chosen, currentUserName);
  }

  Future<void> _deleteTask(TaskView task) async {
    final confirmed = await showDeleteTaskDialog(
      context,
      taskTitle: task.title,
    );
    if (confirmed != true || !mounted) return;
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await ref.read(taskStoreProvider.notifier).deleteTask(task.id);
      if (mounted) _goBack();
    } on ApiError catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(apiErrorMessage(l10n, error))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final type = context.type;
    final user = ref.watch(signedInUserProvider);
    final canEdit = ref.watch(canProvider(Permission.editTask));
    final canDelete = ref.watch(canProvider(Permission.deleteTask));
    final offline = ref.watch(isOnlineProvider).value == false;
    final tasksAsync = ref.watch(taskStoreProvider);
    final currentUserId = user?.id ?? '';
    final currentUserName = user?.fullName ?? '';

    final task = tasksAsync.value
        ?.where((t) => t.id == widget.taskId)
        .firstOrNull;

    return AppScaffold(
      onBack: _goBack,
      trailing: task != null && (canEdit || canDelete)
          ? PopupMenuButton<String>(
              color: AppColors.light,
              icon: const Icon(Icons.more_horiz, color: AppColors.ink),
              onSelected: (value) {
                if (value == 'edit') {
                  context.push(RouteNames.taskEdit(task.id));
                } else if (value == 'delete') {
                  _deleteTask(task);
                }
              },
              itemBuilder: (_) => <PopupMenuEntry<String>>[
                if (canEdit)
                  PopupMenuItem<String>(
                    value: 'edit',
                    child: Text(l10n.tasks_editAction),
                  ),
                if (canDelete)
                  PopupMenuItem<String>(
                    value: 'delete',
                    child: Text(l10n.tasks_deleteAction),
                  ),
              ],
            )
          : null,
      body: tasksAsync.when(
        loading: () => const LoadingSkeleton(rows: 2),
        error: (error, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            InfoBanner(
              text: error is ApiError
                  ? apiErrorMessage(l10n, error)
                  : l10n.common_loadFailed,
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: l10n.common_retry,
              variant: AppButtonVariant.secondary,
              onPressed: () => ref.invalidate(taskStoreProvider),
            ),
          ],
        ),
        data: (_) {
          if (task == null) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                InfoBanner(text: l10n.errors_taskNotFound),
                const SizedBox(height: AppSpacing.md),
                AppButton(
                  label: l10n.tasks_backToTasks,
                  variant: AppButtonVariant.secondary,
                  onPressed: _goBack,
                ),
              ],
            );
          }

          final dates = DateText.fromArb(
            weekdaysShort: l10n.common_weekdaysShort,
            monthsShort: l10n.common_monthsShort,
          );
          final localDeadline = task.deadline.toLocal();
          final localCreated = task.createdAt.toLocal();
          final canChangeStatus =
              !offline && (canEdit || task.assigneeId == currentUserId);
          final initial = task.assigneeName.trim().isEmpty
              ? '?'
              : String.fromCharCode(task.assigneeName.trim().runes.first);

          final ownerText = task.createdByName.isEmpty
              ? task.assigneeName
              : l10n.tasks_ownerAssignedBy(
                  task.assigneeName,
                  task.createdByName,
                );

          return Align(
            alignment: AlignmentDirectional.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Expanded(
                    child: ListView(
                      children: <Widget>[
                        Semantics(
                          header: true,
                          child: AppText(
                            task.title,
                            style: type.heading(type.xxl),
                          ),
                        ),
                        if (task.notes.isNotEmpty) ...<Widget>[
                          const SizedBox(height: AppSpacing.xs),
                          AppText(task.notes, style: type.caption()),
                        ],
                        const SizedBox(height: AppSpacing.md),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppColors.light,
                            borderRadius: BorderRadius.circular(AppRadius.card),
                            border: Border.all(color: AppColors.rule),
                            boxShadow: AppShadows.card,
                          ),
                          child: Padding(
                            padding: const EdgeInsetsDirectional.all(
                              AppSpacing.md,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    AvatarInitial(
                                      initial: initial,
                                      tint: avatarTintForId(task.assigneeId),
                                      size: 32,
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Text(
                                            l10n.tasks_ownerLabel,
                                            style: type.caption(),
                                          ),
                                          const SizedBox(
                                            height: AppSpacing.xxs,
                                          ),
                                          AppText(
                                            ownerText,
                                            style: type.bodyMedium(),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.md),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Container(
                                      width: 32,
                                      height: 32,
                                      decoration: const BoxDecoration(
                                        color: AppColors.paper2,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.calendar_today_outlined,
                                        size: 16,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Text(
                                            l10n.tasks_deadlineLabel,
                                            style: type.caption(),
                                          ),
                                          const SizedBox(
                                            height: AppSpacing.xxs,
                                          ),
                                          AppText(
                                            '${dates.short(localDeadline)}, ${dates.time(localDeadline)}',
                                            style: type.bodyMedium(),
                                          ),
                                          const SizedBox(
                                            height: AppSpacing.xxs,
                                          ),
                                          AppText(
                                            l10n.tasks_reminderLine(
                                              reminderOffsetLabel(
                                                l10n,
                                                task.reminderOffset,
                                              ),
                                            ),
                                            style: type.caption(),
                                          ),
                                          if (task.isOverdue ||
                                              task.dueTomorrow) ...<Widget>[
                                            const SizedBox(
                                              height: AppSpacing.xxs,
                                            ),
                                            Text(
                                              task.isOverdue
                                                  ? l10n.tasks_overdueTag
                                                  : l10n.tasks_dueTomorrowTag,
                                              style: type.label(
                                                color: task.isOverdue
                                                    ? AppColors.lateInk
                                                    : AppColors.accentDeep,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Semantics(
                                header: true,
                                child: Text(
                                  l10n.tasks_statusLabel,
                                  style: type.label(),
                                ),
                              ),
                            ),
                            if (canChangeStatus)
                              AppLinkButton(
                                label: l10n.tasks_changeStatus,
                                onPressed: _busy
                                    ? null
                                    : () => _openStatusSheet(
                                        task,
                                        currentUserName,
                                      ),
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: <Widget>[
                            for (final status in TaskStatus.values)
                              AppChoiceChip(
                                label: taskStatusLabel(l10n, status),
                                selected: task.status == status,
                                onTap: canChangeStatus && !_busy
                                    ? () => _changeStatus(
                                        task,
                                        status,
                                        currentUserName,
                                      )
                                    : null,
                              ),
                          ],
                        ),
                        if (!canChangeStatus && !offline) ...<Widget>[
                          const SizedBox(height: AppSpacing.sm),
                          InfoBanner(
                            icon: Icons.lock_outline,
                            text: l10n.tasks_onlyOwnerCanChange(
                              task.assigneeName,
                            ),
                          ),
                        ],
                        if (task.createdByName.isNotEmpty) ...<Widget>[
                          const SizedBox(height: AppSpacing.md),
                          AppText(
                            l10n.tasks_createdByOn(
                              task.createdByName,
                              dates.short(localCreated),
                            ),
                            style: type.caption(),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (canEdit || canDelete) ...<Widget>[
                    const SizedBox(height: AppSpacing.sm),
                    if (canEdit)
                      AppButton(
                        label: l10n.tasks_editAction,
                        icon: Icons.edit_outlined,
                        onPressed: _busy || offline
                            ? null
                            : () => context.push(RouteNames.taskEdit(task.id)),
                      ),
                    if (canEdit && canDelete)
                      const SizedBox(height: AppSpacing.xs),
                    if (canDelete)
                      AppButton(
                        label: l10n.tasks_deleteAction,
                        icon: Icons.delete_outline,
                        variant: AppButtonVariant.secondary,
                        onPressed: _busy || offline
                            ? null
                            : () => _deleteTask(task),
                      ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

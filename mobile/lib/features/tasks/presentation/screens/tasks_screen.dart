import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/data/task_store.dart';
import 'package:tandem/core/domain/enums/task_status.dart';
import 'package:tandem/core/domain/models/task_view_model.dart';
import 'package:tandem/core/domain/models/team_member_view_model.dart';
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
import 'package:tandem/core/utils/task_labels.dart';
import 'package:tandem/core/widgets/app_button.dart';
import 'package:tandem/core/widgets/app_chip.dart';
import 'package:tandem/core/widgets/app_text.dart';
import 'package:tandem/core/widgets/empty_state.dart';
import 'package:tandem/core/widgets/info_banner.dart';
import 'package:tandem/core/widgets/loading_skeleton.dart';
import 'package:tandem/core/widgets/offline_banner.dart';
import 'package:tandem/core/widgets/progress_bar.dart';
import 'package:tandem/core/widgets/segmented_filter.dart';
import 'package:tandem/features/tasks/presentation/widgets/task_completed_sheet.dart';
import 'package:tandem/features/tasks/presentation/widgets/task_row_card.dart';

enum _TaskScope { mine, everyone }

/// Screens 007 (My tasks), 010 (Empty state), 022 (One-member filter),
/// 029 (Offline) and 057 (Member view).
///
/// Embedded inside `AppShell` (which owns the bottom navigation bar).
class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({
    super.key,
    this.initialMemberId,
    this.showEveryone = false,
  });

  final String? initialMemberId;
  final bool showEveryone;

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  late _TaskScope _scope;
  String? _selectedMemberId;
  bool _memberFilterMode = false;

  @override
  void initState() {
    super.initState();
    _syncFromWidget();
  }

  @override
  void didUpdateWidget(covariant TasksScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialMemberId != widget.initialMemberId ||
        oldWidget.showEveryone != widget.showEveryone) {
      _syncFromWidget();
    }
  }

  void _syncFromWidget() {
    if (widget.initialMemberId != null && widget.initialMemberId!.isNotEmpty) {
      _memberFilterMode = true;
      _selectedMemberId = widget.initialMemberId;
      _scope = _TaskScope.everyone;
    } else {
      _memberFilterMode = false;
      _selectedMemberId = null;
      _scope = widget.showEveryone ? _TaskScope.everyone : _TaskScope.mine;
    }
  }

  Future<void> _toggleDone(
    TaskView task,
    bool checked,
    String currentUserName,
  ) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final previous = task.status;
    final next = checked ? TaskStatus.done : TaskStatus.todo;
    final store = ref.read(taskStoreProvider.notifier);

    try {
      final updated = await store.setStatus(task.id, next);
      if (!mounted || next != TaskStatus.done) return;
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
    } on ApiError catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(apiErrorMessage(l10n, error))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final type = context.type;
    final user = ref.watch(signedInUserProvider);
    final canCreate = ref.watch(canProvider(Permission.createTask));
    final canEditAny = ref.watch(canProvider(Permission.editTask));
    final tasksAsync = ref.watch(taskStoreProvider);
    final members =
        ref.watch(activeTeamMembersProvider).value ?? const <TeamMemberView>[];
    final offline = ref.watch(isOnlineProvider).value == false;
    final currentUserId = user?.id ?? '';
    final currentUserName = user?.fullName ?? '';

    return SafeArea(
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
                Semantics(
                  header: true,
                  child: Text(l10n.tasks_title, style: type.heading(type.xxl)),
                ),
                const SizedBox(height: AppSpacing.sm),
                Expanded(
                  child: tasksAsync.when(
                    loading: () => ListView(
                      children: <Widget>[
                        LoadingSkeleton(
                          rows: 4,
                          semanticsLabel: l10n.tasks_loading,
                        ),
                      ],
                    ),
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
                    data: (teamTasks) {
                      final doneCount = teamTasks
                          .where((task) => task.isDone)
                          .length;
                      final List<TaskView> filtered;
                      if (!canCreate) {
                        filtered = teamTasks
                            .where((t) => t.assigneeId == currentUserId)
                            .toList();
                      } else if (_memberFilterMode) {
                        filtered = _selectedMemberId == null
                            ? teamTasks
                            : teamTasks
                                  .where(
                                    (t) => t.assigneeId == _selectedMemberId,
                                  )
                                  .toList();
                      } else if (_scope == _TaskScope.everyone) {
                        filtered = teamTasks;
                      } else {
                        filtered = teamTasks
                            .where((t) => t.assigneeId == currentUserId)
                            .toList();
                      }

                      final inProgress = filtered
                          .where((t) => t.status == TaskStatus.inProgress)
                          .toList();
                      final todo = filtered
                          .where((t) => t.status == TaskStatus.todo)
                          .toList();
                      final done = filtered
                          .where((t) => t.status == TaskStatus.done)
                          .toList();

                      return RefreshIndicator(
                        onRefresh: () =>
                            ref.read(taskStoreProvider.notifier).reload(),
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: <Widget>[
                            if (offline) ...<Widget>[
                              const OfflineBanner(),
                              const SizedBox(height: AppSpacing.sm),
                            ],
                            _TeamProgressCard(
                              done: doneCount,
                              total: teamTasks.length,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            if (!canCreate) ...<Widget>[
                              InfoBanner(
                                icon: Icons.lock_outline,
                                text: l10n.tasks_memberBanner,
                              ),
                              const SizedBox(height: AppSpacing.md),
                            ] else if (_memberFilterMode) ...<Widget>[
                              Wrap(
                                spacing: AppSpacing.xs,
                                runSpacing: AppSpacing.xs,
                                children: <Widget>[
                                  AppChoiceChip(
                                    label: l10n.tasks_filterEveryone,
                                    selected: _selectedMemberId == null,
                                    onTap: () => setState(
                                      () => _selectedMemberId = null,
                                    ),
                                  ),
                                  for (final member in members)
                                    AppChoiceChip(
                                      label: member.fullName,
                                      selected:
                                          _selectedMemberId == member.userId,
                                      onTap: () => setState(
                                        () => _selectedMemberId = member.userId,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.md),
                            ] else ...<Widget>[
                              SegmentedFilter<_TaskScope>(
                                value: _scope,
                                options: <SegmentOption<_TaskScope>>[
                                  SegmentOption<_TaskScope>(
                                    value: _TaskScope.mine,
                                    label: l10n.tasks_filterMine,
                                  ),
                                  SegmentOption<_TaskScope>(
                                    value: _TaskScope.everyone,
                                    label: l10n.tasks_filterEveryone,
                                  ),
                                ],
                                onChanged: (value) =>
                                    setState(() => _scope = value),
                              ),
                              const SizedBox(height: AppSpacing.md),
                            ],
                            if (filtered.isEmpty)
                              Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  top: AppSpacing.xl,
                                ),
                                child: EmptyState(
                                  title: l10n.tasks_emptyTitle,
                                  body: canCreate
                                      ? l10n.tasks_emptyBodyCreator
                                      : l10n.tasks_emptyBodyMember,
                                  action: canCreate
                                      ? AppButton(
                                          label: l10n.tasks_newTask,
                                          icon: Icons.add_rounded,
                                          expand: false,
                                          onPressed: offline
                                              ? null
                                              : () => context.push(
                                                  RouteNames.newTask,
                                                ),
                                        )
                                      : null,
                                ),
                              )
                            else ...<Widget>[
                              if (inProgress.isNotEmpty)
                                _TaskGroup(
                                  heading: taskStatusLabel(
                                    l10n,
                                    TaskStatus.inProgress,
                                  ),
                                  tasks: inProgress,
                                  canEditAny: canEditAny,
                                  currentUserId: currentUserId,
                                  offline: offline,
                                  onTapTask: (t) =>
                                      context.push(RouteNames.taskDetail(t.id)),
                                  onToggleDone: (t, v) =>
                                      _toggleDone(t, v, currentUserName),
                                ),
                              if (todo.isNotEmpty)
                                _TaskGroup(
                                  heading: taskStatusLabel(
                                    l10n,
                                    TaskStatus.todo,
                                  ),
                                  tasks: todo,
                                  canEditAny: canEditAny,
                                  currentUserId: currentUserId,
                                  offline: offline,
                                  onTapTask: (t) =>
                                      context.push(RouteNames.taskDetail(t.id)),
                                  onToggleDone: (t, v) =>
                                      _toggleDone(t, v, currentUserName),
                                ),
                              if (done.isNotEmpty)
                                _TaskGroup(
                                  heading: taskStatusLabel(
                                    l10n,
                                    TaskStatus.done,
                                  ),
                                  tasks: done,
                                  canEditAny: canEditAny,
                                  currentUserId: currentUserId,
                                  offline: offline,
                                  onTapTask: (t) =>
                                      context.push(RouteNames.taskDetail(t.id)),
                                  onToggleDone: (t, v) =>
                                      _toggleDone(t, v, currentUserName),
                                ),
                              if (canCreate) ...<Widget>[
                                const SizedBox(height: AppSpacing.xs),
                                Align(
                                  alignment: AlignmentDirectional.centerEnd,
                                  child: AppButton(
                                    label: l10n.tasks_newTask,
                                    icon: Icons.add_rounded,
                                    expand: false,
                                    onPressed: offline
                                        ? null
                                        : () =>
                                              context.push(RouteNames.newTask),
                                  ),
                                ),
                              ],
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TeamProgressCard extends StatelessWidget {
  const _TeamProgressCard({required this.done, required this.total});

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final type = context.type;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.light,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.rule),
        boxShadow: AppShadows.card,
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xxs,
              children: <Widget>[
                Text(l10n.tasks_teamProgress, style: type.label()),
                AppText(
                  l10n.tasks_progressCount(done, total),
                  style: type.caption(),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            AppProgressBar(fraction: total == 0 ? 0 : done / total),
          ],
        ),
      ),
    );
  }
}

class _TaskGroup extends StatelessWidget {
  const _TaskGroup({
    required this.heading,
    required this.tasks,
    required this.canEditAny,
    required this.currentUserId,
    required this.offline,
    required this.onTapTask,
    required this.onToggleDone,
  });

  final String heading;
  final List<TaskView> tasks;
  final bool canEditAny;
  final String currentUserId;
  final bool offline;
  final ValueChanged<TaskView> onTapTask;
  final void Function(TaskView task, bool done) onToggleDone;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(heading, style: context.type.label()),
        ),
        const SizedBox(height: AppSpacing.xs),
        for (final task in tasks) ...<Widget>[
          TaskRowCard(
            key: ValueKey<String>('task-row-${task.id}'),
            task: task,
            canToggle:
                !offline && (canEditAny || task.assigneeId == currentUserId),
            onTap: () => onTapTask(task),
            onToggleDone: (value) => onToggleDone(task, value),
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }
}

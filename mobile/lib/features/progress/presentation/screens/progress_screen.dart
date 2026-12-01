import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tandem/core/data/task_store.dart';
import 'package:tandem/core/domain/enums/task_status.dart';
import 'package:tandem/core/domain/models/task_view_model.dart';
import 'package:tandem/core/domain/models/team_member_view_model.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/mock/mock_providers.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/network/error_messages.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/theme/app_colors.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';
import 'package:tandem/core/widgets/app_button.dart';
import 'package:tandem/core/widgets/app_text.dart';
import 'package:tandem/core/widgets/avatar_initial.dart';
import 'package:tandem/core/widgets/info_banner.dart';
import 'package:tandem/core/widgets/loading_skeleton.dart';
import 'package:tandem/core/widgets/progress_bar.dart';
import 'package:tandem/core/widgets/segmented_filter.dart';

enum _ProgressRange { thisWeek, allTasks }

/// Screen 011 (Progress): overall completion and per-person progress bars.
///
/// Embedded inside `AppShell` (which owns the bottom navigation bar).
class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({super.key});

  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  _ProgressRange _range = _ProgressRange.allTasks;

  List<TaskView> _filter(List<TaskView> tasks, DateTime now) {
    if (_range == _ProgressRange.allTasks) return tasks;
    final localNow = now.toLocal();
    final today = DateTime(localNow.year, localNow.month, localNow.day);
    final monday = today.subtract(Duration(days: localNow.weekday - 1));
    final nextMonday = monday.add(const Duration(days: 7));
    return tasks.where((task) {
      final d = task.deadline.toLocal();
      final day = DateTime(d.year, d.month, d.day);
      return !day.isBefore(monday) && day.isBefore(nextMonday);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final type = context.type;
    final now = ref.watch(mockClockProvider).now();
    final tasksAsync = ref.watch(taskStoreProvider);
    final members =
        ref.watch(activeTeamMembersProvider).value ?? const <TeamMemberView>[];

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
                  child: Text(
                    l10n.progress_title,
                    style: type.heading(type.xxl),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Expanded(
                  child: tasksAsync.when(
                    loading: () => ListView(
                      children: const <Widget>[LoadingSkeleton(rows: 4)],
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
                    data: (allTasks) {
                      final tasks = _filter(allTasks, now);
                      final done = tasks
                          .where((t) => t.status == TaskStatus.done)
                          .length;
                      final inProgress = tasks
                          .where((t) => t.status == TaskStatus.inProgress)
                          .length;
                      final todo = tasks
                          .where((t) => t.status == TaskStatus.todo)
                          .length;

                      return RefreshIndicator(
                        onRefresh: () =>
                            ref.read(taskStoreProvider.notifier).reload(),
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: <Widget>[
                            SegmentedFilter<_ProgressRange>(
                              value: _range,
                              options: <SegmentOption<_ProgressRange>>[
                                SegmentOption<_ProgressRange>(
                                  value: _ProgressRange.thisWeek,
                                  label: l10n.progress_thisWeek,
                                ),
                                SegmentOption<_ProgressRange>(
                                  value: _ProgressRange.allTasks,
                                  label: l10n.progress_allTasks,
                                ),
                              ],
                              onChanged: (value) =>
                                  setState(() => _range = value),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            _ProgressOverviewCard(
                              done: done,
                              inProgress: inProgress,
                              todo: todo,
                              total: tasks.length,
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            Semantics(
                              header: true,
                              child: Text(
                                l10n.progress_byPerson,
                                style: type.heading(type.md),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            for (final member in members)
                              _MemberProgressRow(
                                member: member,
                                tasks: tasks
                                    .where((t) => t.assigneeId == member.userId)
                                    .toList(),
                                onTap: () => context.go(
                                  '${RouteNames.tasks}?memberId=${member.userId}',
                                ),
                              ),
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

class _ProgressOverviewCard extends StatelessWidget {
  const _ProgressOverviewCard({
    required this.done,
    required this.inProgress,
    required this.todo,
    required this.total,
  });

  final int done;
  final int inProgress;
  final int todo;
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
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                AppText('$done', style: type.heading(type.xxxl)),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(bottom: 4),
                    child: AppText(
                      l10n.progress_ofTasksDone(total),
                      style: type.caption(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            _SegmentedBar(
              done: done,
              inProgress: inProgress,
              todo: todo,
              total: total,
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.xs,
              children: <Widget>[
                _LegendDot(
                  color: AppColors.accent,
                  label: l10n.progress_doneCount(done),
                ),
                _LegendDot(
                  color: AppColors.accentSoft,
                  label: l10n.progress_inProgressCount(inProgress),
                ),
                _LegendDot(
                  color: AppColors.paper3,
                  label: l10n.progress_todoCount(todo),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SegmentedBar extends StatelessWidget {
  const _SegmentedBar({
    required this.done,
    required this.inProgress,
    required this.todo,
    required this.total,
  });

  final int done;
  final int inProgress;
  final int todo;
  final int total;

  @override
  Widget build(BuildContext context) {
    if (total == 0) {
      return const AppProgressBar(fraction: 0, height: 10);
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: SizedBox(
        height: 10,
        child: Row(
          children: <Widget>[
            if (done > 0)
              Expanded(
                flex: done,
                child: const ColoredBox(
                  color: AppColors.accent,
                  child: SizedBox.expand(),
                ),
              ),
            if (inProgress > 0)
              Expanded(
                flex: inProgress,
                child: const ColoredBox(
                  color: AppColors.accentSoft,
                  child: SizedBox.expand(),
                ),
              ),
            if (todo > 0)
              Expanded(
                flex: todo,
                child: const ColoredBox(
                  color: AppColors.paper3,
                  child: SizedBox.expand(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Flexible(child: AppText(label, style: context.type.caption())),
      ],
    );
  }
}

class _MemberProgressRow extends StatelessWidget {
  const _MemberProgressRow({
    required this.member,
    required this.tasks,
    required this.onTap,
  });

  final TeamMemberView member;
  final List<TaskView> tasks;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final type = context.type;
    final done = tasks.where((t) => t.isDone).length;
    final ratio = tasks.isEmpty ? 0.0 : done / tasks.length;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.minTap),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            vertical: AppSpacing.sm,
            horizontal: AppSpacing.xxs,
          ),
          child: Row(
            children: <Widget>[
              AvatarInitial(
                initial: member.initial,
                tint: avatarTintForId(member.userId),
                size: 32,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: AppText(
                            member.fullName,
                            maxLines: 1,
                            style: type.bodyMedium(),
                          ),
                        ),
                        AppText(
                          l10n.tasks_progressCount(done, tasks.length),
                          style: type.caption(),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    AppProgressBar(fraction: ratio, height: 8),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

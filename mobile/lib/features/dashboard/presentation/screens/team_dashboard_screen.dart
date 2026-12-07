import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/app_context.dart';
import 'package:tandem/core/data/task_store.dart';
import 'package:tandem/core/domain/models/task_view_model.dart';
import 'package:tandem/core/domain/models/team_member_view_model.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/mock/mock_clock.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/network/error_messages.dart';
import 'package:tandem/core/permissions/permission.dart';
import 'package:tandem/core/router/navigation.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/theme/app_colors.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';
import 'package:tandem/core/utils/date_text.dart';
import 'package:tandem/core/utils/task_labels.dart';
import 'package:tandem/core/widgets/app_button.dart';
import 'package:tandem/core/widgets/app_text.dart';
import 'package:tandem/core/widgets/avatar_initial.dart';
import 'package:tandem/core/widgets/info_banner.dart';
import 'package:tandem/core/widgets/loading_skeleton.dart';
import 'package:tandem/core/widgets/offline_banner.dart';
import 'package:tandem/core/widgets/progress_bar.dart';

/// Screens 006 (Team dashboard) and 052 (Dashboard, new team).
///
/// Embedded inside `AppShell` (which owns the bottom navigation bar).
class TeamDashboardScreen extends StatelessWidget {
  const TeamDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final type = context.type;
    final dates = DateText.fromArb(
      weekdaysShort: l10n.common_weekdaysShort,
      monthsShort: l10n.common_monthsShort,
    );
    final now = context.read<MockClock>().now().toLocal();
    final activeTeam = context.watch<ActiveTeamCubit>().state;
    final user = context.watchSignedInUser();
    final tasksCubit = context.watch<TaskStoreCubit>();
    final tasksAsync = tasksCubit.state;
    final members =
        context.watch<ActiveTeamMembersCubit>().state.value ??
        const <TeamMemberView>[];
    final canCreate = context.watchCan(Permission.createTask);
    final canInvite = context.watchCan(Permission.manageMembers);
    final offline = context.watchIsOffline();

    final teamName = activeTeam.teamName ?? l10n.appName;
    final teamId = activeTeam.teamId;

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
                Row(
                  children: <Widget>[
                    Expanded(
                      child: InkWell(
                        onTap: () =>
                            context.pushTo<void>(RouteNames.teamSwitcher),
                        borderRadius: BorderRadius.circular(AppRadius.input),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minHeight: AppSpacing.minTap,
                          ),
                          child: Semantics(
                            button: true,
                            label: '$teamName. ${l10n.dashboard_switchTeam}',
                            excludeSemantics: true,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Flexible(
                                      child: AppText(
                                        teamName,
                                        maxLines: 1,
                                        style: type.heading(type.lg),
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.xxs),
                                    const Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      size: 20,
                                      color: AppColors.muted,
                                    ),
                                  ],
                                ),
                                AppText(
                                  dates.short(now),
                                  style: type.caption(),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    _HeaderIconButton(
                      icon: Icons.notifications_none_rounded,
                      semanticsLabel: l10n.notifications_alertsTitle,
                      onTap: () => context.pushTo<void>(RouteNames.alerts),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Semantics(
                      button: true,
                      label: l10n.settings_profileSettingsTitle,
                      excludeSemantics: true,
                      child: Material(
                        color: AppColors.light,
                        shape: const CircleBorder(
                          side: BorderSide(color: AppColors.rule),
                        ),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () =>
                              context.pushTo<void>(RouteNames.profileSettings),
                          child: SizedBox(
                            width: AppSpacing.minTap,
                            height: AppSpacing.minTap,
                            child: Center(
                              child: AvatarInitial(
                                initial: user?.initial ?? '?',
                                tint: avatarTintForId(user?.id ?? ''),
                                size: 32,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Expanded(
                  child: tasksAsync.when(
                    loading: () => ListView(
                      children: const <Widget>[LoadingSkeleton(rows: 3)],
                    ),
                    error: (error) => Column(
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
                          onPressed: tasksCubit.load,
                        ),
                      ],
                    ),
                    data: (tasks) {
                      if (tasks.isEmpty) {
                        return _NewTeamDashboardBody(
                          teamId: teamId,
                          memberCount: members.length,
                          canCreate: canCreate,
                          canInvite: canInvite,
                          offline: offline,
                        );
                      }

                      final done = tasks.where((t) => t.isDone).length;
                      final open = tasks.length - done;
                      final overdue = tasks.where((t) => t.isOverdue).length;
                      final percent = ((done / tasks.length) * 100).round();
                      final dueNext = tasks
                          .where((t) => !t.isDone)
                          .take(3)
                          .toList();

                      return RefreshIndicator(
                        onRefresh: tasksCubit.reload,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: <Widget>[
                            if (offline) ...<Widget>[
                              const OfflineBanner(),
                              const SizedBox(height: AppSpacing.sm),
                            ],
                            _DashboardSummaryCard(
                              done: done,
                              total: tasks.length,
                              open: open,
                              overdue: overdue,
                              percent: percent,
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: AppSpacing.sm,
                              children: <Widget>[
                                Semantics(
                                  header: true,
                                  child: Text(
                                    l10n.dashboard_dueNext,
                                    style: type.heading(type.md),
                                  ),
                                ),
                                AppLinkButton(
                                  label: l10n.dashboard_seeAll,
                                  onPressed: () => context.goTo<void>(
                                    '${RouteNames.tasks}?scope=everyone',
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            if (dueNext.isEmpty)
                              Padding(
                                padding: const EdgeInsetsDirectional.symmetric(
                                  vertical: AppSpacing.sm,
                                ),
                                child: Text(
                                  l10n.dashboard_nothingDueYet,
                                  style: type.caption(),
                                ),
                              )
                            else
                              for (final task in dueNext) ...<Widget>[
                                _DueNextCard(
                                  task: task,
                                  dates: dates,
                                  onTap: () => context.pushTo<void>(
                                    RouteNames.taskDetail(task.id),
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                              ],
                            if (members.isNotEmpty) ...<Widget>[
                              const SizedBox(height: AppSpacing.md),
                              Semantics(
                                header: true,
                                child: Text(
                                  l10n.dashboard_whoHasWhat,
                                  style: type.heading(type.md),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              _WhoHasWhatRow(
                                members: members,
                                tasks: tasks,
                                onSelectMember: (id) => context.goTo<void>(
                                  '${RouteNames.tasks}?memberId=$id',
                                ),
                              ),
                            ],
                            if (canCreate) ...<Widget>[
                              const SizedBox(height: AppSpacing.lg),
                              Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: AppButton(
                                  label: l10n.tasks_newTask,
                                  icon: Icons.add_rounded,
                                  expand: false,
                                  onPressed: offline
                                      ? null
                                      : () => context.pushTo<void>(
                                          RouteNames.newTask,
                                        ),
                                ),
                              ),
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

class _NewTeamDashboardBody extends StatelessWidget {
  const _NewTeamDashboardBody({
    required this.teamId,
    required this.memberCount,
    required this.canCreate,
    required this.canInvite,
    required this.offline,
  });

  final String? teamId;
  final int memberCount;
  final bool canCreate;
  final bool canInvite;
  final bool offline;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final type = context.type;
    return ListView(
      children: <Widget>[
        if (offline) ...<Widget>[
          const OfflineBanner(),
          const SizedBox(height: AppSpacing.sm),
        ],
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.light,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.rule),
            boxShadow: AppShadows.card,
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Semantics(
                  header: true,
                  child: Text(
                    l10n.dashboard_newTeamTitle,
                    style: type.heading(type.md),
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(l10n.dashboard_newTeamBody, style: type.caption()),
                const SizedBox(height: AppSpacing.md),
                _SetupStepRow(
                  done: true,
                  label: l10n.dashboard_newTeamStepCreate,
                ),
                const SizedBox(height: AppSpacing.xs),
                _SetupStepRow(
                  done: false,
                  label: l10n.dashboard_newTeamStepAddTasks,
                ),
                const SizedBox(height: AppSpacing.xs),
                _SetupStepRow(
                  done: memberCount > 1,
                  label: l10n.dashboard_newTeamStepInvite,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Semantics(
          header: true,
          child: Text(l10n.dashboard_dueNext, style: type.heading(type.md)),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(l10n.dashboard_nothingDueYet, style: type.caption()),
        const SizedBox(height: AppSpacing.lg),
        if (canCreate)
          AppButton(
            label: l10n.dashboard_addTask,
            onPressed: offline
                ? null
                : () => context.pushTo<void>(RouteNames.newTask),
          ),
        if (canInvite && teamId != null) ...<Widget>[
          const SizedBox(height: AppSpacing.xs),
          AppButton(
            label: l10n.dashboard_inviteTeammates,
            variant: AppButtonVariant.secondary,
            onPressed: () => context.pushTo<void>(RouteNames.invite(teamId!)),
          ),
        ],
      ],
    );
  }
}

class _SetupStepRow extends StatelessWidget {
  const _SetupStepRow({required this.done, required this.label});

  final bool done;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(
          done
              ? Icons.check_box_rounded
              : Icons.check_box_outline_blank_rounded,
          size: 22,
          color: done ? AppColors.accent : AppColors.muted,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: Text(label, style: context.type.body())),
      ],
    );
  }
}

class _DashboardSummaryCard extends StatelessWidget {
  const _DashboardSummaryCard({
    required this.done,
    required this.total,
    required this.open,
    required this.overdue,
    required this.percent,
  });

  final int done;
  final int total;
  final int open;
  final int overdue;
  final int percent;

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
              runSpacing: AppSpacing.xs,
              children: <Widget>[
                AppText(
                  l10n.dashboard_doneCount(done, total),
                  style: type.heading(type.md),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.accentSoft,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xxs,
                    ),
                    child: AppText(
                      l10n.dashboard_percent(percent),
                      style: type.label(color: AppColors.accentDeep),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            AppProgressBar(fraction: total == 0 ? 0 : done / total),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: <Widget>[
                AppText(l10n.dashboard_stillOpen(open), style: type.caption()),
                if (overdue > 0)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.late,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Padding(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xxs,
                      ),
                      child: AppText(
                        l10n.dashboard_overdueCount(overdue),
                        style: type.caption(color: AppColors.lateInk),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DueNextCard extends StatelessWidget {
  const _DueNextCard({
    required this.task,
    required this.dates,
    required this.onTap,
  });

  final TaskView task;
  final DateText dates;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final type = context.type;
    final radius = BorderRadius.circular(AppRadius.card);
    final initial = task.assigneeName.trim().isEmpty
        ? '?'
        : String.fromCharCode(task.assigneeName.trim().runes.first);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: task.isOverdue ? AppColors.late : AppColors.light,
        borderRadius: radius,
        border: Border.all(color: AppColors.rule),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSpacing.minTap),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: <Widget>[
                  AvatarInitial(
                    initial: initial,
                    tint: avatarTintForId(task.assigneeId),
                    size: 32,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        AppText(
                          task.title,
                          maxLines: 1,
                          style: type.bodyMedium(),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        AppText(
                          taskOwnerLine(l10n, task),
                          maxLines: 1,
                          style: type.caption(
                            color: task.isOverdue
                                ? AppColors.lateInk
                                : AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 30,
                    margin: const EdgeInsetsDirectional.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                    color: AppColors.rule,
                  ),
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 52,
                      maxWidth: 96,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: AppText(
                        dates.stub(task.deadline.toLocal()),
                        textAlign: TextAlign.center,
                        style: type.mono(size: type.xs),
                      ),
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
}

class _WhoHasWhatRow extends StatelessWidget {
  const _WhoHasWhatRow({
    required this.members,
    required this.tasks,
    required this.onSelectMember,
  });

  final List<TeamMemberView> members;
  final List<TaskView> tasks;
  final ValueChanged<String> onSelectMember;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final type = context.type;
    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.sm,
      children: <Widget>[
        for (final member in members)
          InkWell(
            onTap: () => onSelectMember(member.userId),
            borderRadius: BorderRadius.circular(AppRadius.input),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: 68,
                minHeight: AppSpacing.minTap,
              ),
              child: Padding(
                padding: const EdgeInsetsDirectional.all(AppSpacing.xxs),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    AvatarInitial(
                      initial: member.initial,
                      tint: avatarTintForId(member.userId),
                      size: 38,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    AppText(
                      member.fullName.split(' ').first,
                      maxLines: 1,
                      style: type.bodyMedium(size: type.xs),
                    ),
                    AppText(
                      l10n.dashboard_openCount(
                        tasks
                            .where(
                              (t) => t.assigneeId == member.userId && !t.isDone,
                            )
                            .length,
                      ),
                      style: type.caption(),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.semanticsLabel,
    required this.onTap,
  });

  final IconData icon;
  final String semanticsLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticsLabel,
      excludeSemantics: true,
      child: Material(
        color: AppColors.light,
        shape: const CircleBorder(side: BorderSide(color: AppColors.rule)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: AppSpacing.minTap,
            height: AppSpacing.minTap,
            child: Icon(icon, size: 22, color: AppColors.ink),
          ),
        ),
      ),
    );
  }
}

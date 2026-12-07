import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/models/team_member_view_model.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/network/error_messages.dart';
import 'package:tandem/core/permissions/permission.dart';
import 'package:tandem/core/permissions/role_permissions.dart';
import 'package:tandem/core/router/navigation.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';
import 'package:tandem/core/widgets/app_button.dart';
import 'package:tandem/core/widgets/info_banner.dart';
import 'package:tandem/core/widgets/loading_skeleton.dart';
import 'package:tandem/features/teams/data/team_repository.dart';
import 'package:tandem/features/teams/presentation/state/my_teams_controller.dart';
import 'package:tandem/features/teams/presentation/state/team_members_controller.dart';
import 'package:tandem/features/teams/presentation/widgets/change_role_sheet.dart';
import 'package:tandem/features/teams/presentation/widgets/last_admin_guard_sheet.dart';
import 'package:tandem/features/teams/presentation/widgets/member_action_outcome.dart';
import 'package:tandem/features/teams/presentation/widgets/remove_member_dialog.dart';
import 'package:tandem/features/teams/presentation/widgets/team_member_row.dart';
import 'package:tandem/features/teams/presentation/widgets/teams_load_error.dart';
import 'package:tandem/features/teams/presentation/widgets/teams_page.dart';
import 'package:tandem/features/teams/presentation/widgets/teams_snack.dart';

/// Screen 013 (Arabic: 099): the people in a team and their roles.
///
/// Everyone in the team sees the list. An Admin (`manage_roles`) can open a
/// person to change the role or remove them, and (`manage_members`) can go to
/// Invite members. What the person may do is read from their own row of this
/// team, so it is right even when this is not the active team. Hiding things
/// here is UX only: the repository checks again, and the backend will decide.
///
/// The only Admin of a team opens the last-Admin guard instead of the role
/// sheet: their role cannot change.
class TeamAndRolesScreen extends StatelessWidget {
  const TeamAndRolesScreen({
    required this.teamId,
    super.key,
    this.isTab = false,
  });

  final String teamId;

  /// True when shown as the Team tab: no back button, because there is
  /// nothing to go back to.
  final bool isTab;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<TeamMembersCubit>(
      create: (context) => TeamMembersCubit(
        teamId: teamId,
        repository: context.read<TeamRepository>(),
        authCubit: context.read<AuthCubit>(),
        myTeamsCubit: context.read<MyTeamsCubit>(),
      ),
      child: _TeamAndRolesView(teamId: teamId, isTab: isTab),
    );
  }
}

class _TeamAndRolesView extends StatefulWidget {
  const _TeamAndRolesView({required this.teamId, required this.isTab});

  final String teamId;
  final bool isTab;

  @override
  State<_TeamAndRolesView> createState() => _TeamAndRolesViewState();
}

class _TeamAndRolesViewState extends State<_TeamAndRolesView> {
  bool _showAdminHint = false;

  TeamMembersCubit get _cubit => context.read<TeamMembersCubit>();

  Future<void> _open(TeamMemberView member) async {
    if (member.isLastAdmin) {
      final chose = await showLastAdminGuardSheet(context);
      if (!mounted) return;
      if (chose ?? false) setState(() => _showAdminHint = true);
      return;
    }
    final outcome = await showChangeRoleSheet(
      context: context,
      cubit: _cubit,
      member: member,
    );
    if (!mounted) return;
    await _handle(outcome, member);
  }

  Future<void> _handle(
    MemberActionOutcome? outcome,
    TeamMemberView member,
  ) async {
    final l10n = context.l10n;
    switch (outcome) {
      case null:
        return;
      case MemberActionOutcome.roleChanged:
        showTeamsSnack(context, l10n.teams_changeRoleSaved);
      case MemberActionOutcome.removed:
        showTeamsSnack(context, l10n.teams_removed);
      case MemberActionOutcome.removeRequested:
        final removal = await showRemoveMemberSheet(
          context: context,
          cubit: _cubit,
          member: member,
        );
        if (!mounted) return;
        await _handle(removal, member);
      case MemberActionOutcome.lastAdmin:
        await _refresh();
        if (!mounted) return;
        await showLastAdminGuardSheet(context);
      case MemberActionOutcome.stale:
        await _refresh();
        if (!mounted) return;
        showTeamsSnack(context, l10n.teams_memberGone);
      case MemberActionOutcome.forbidden:
        await _refresh();
        if (!mounted) return;
        showTeamsSnack(context, l10n.teams_notAllowed);
    }
  }

  Future<void> _refresh() async {
    try {
      await _cubit.reload();
    } on Object {
      // Keep showing what is already loaded.
    }
  }

  void _goBack() {
    if (context.canGoBack()) {
      context.goBack<void>();
    } else {
      context.goTo<void>(RouteNames.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.watch<TeamMembersCubit>();
    final members = cubit.state;
    final list = members.value;

    return TeamsPage(
      title: l10n.teams_membersTitle,
      subtitle: list == null ? null : l10n.teams_membersCount(list.length),
      onBack: widget.isTab ? null : _goBack,
      actions: const <Widget>[],
      embedded: widget.isTab,
      children: <Widget>[
        members.when(
          loading: () => const LoadingSkeleton(),
          error: (error) => TeamsLoadError(
            message: error is ApiError ? apiErrorMessage(l10n, error) : null,
            onRetry: cubit.load,
            secondary: AppLinkButton(
              label: l10n.teams_switcherTitle,
              onPressed: () => context.goTo<void>(RouteNames.teamSwitcher),
            ),
          ),
          data: _buildList,
        ),
      ],
    );
  }

  Widget _buildList(List<TeamMemberView> list) {
    final l10n = context.l10n;
    final me = list.where((m) => m.isCurrentUser).firstOrNull;
    final canInvite = me != null && can(me.role, Permission.manageMembers);
    final canChangeRoles = me != null && can(me.role, Permission.manageRoles);
    final canEditTeam = me != null && can(me.role, Permission.manageTeam);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (_showAdminHint) ...<Widget>[
          InfoBanner(
            key: const ValueKey<String>('choose-new-admin-hint'),
            text: l10n.teams_chooseNewAdminHint,
            icon: Icons.info_outline,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        // A Wrap, not a Row: at a large text size the link no longer fits
        // beside the heading and drops to its own line instead of overflowing.
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.sm,
          children: <Widget>[
            Semantics(
              header: true,
              child: Text(
                l10n.teams_membersHeading,
                style: context.type.heading(context.type.lg),
              ),
            ),
            if (canInvite)
              AppLinkButton(
                key: const ValueKey<String>('team-invite-link'),
                label: l10n.teams_inviteTitle,
                onPressed: () =>
                    context.pushTo<void>(RouteNames.invite(widget.teamId)),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        for (final member in list) ...<Widget>[
          TeamMemberRow(
            key: ValueKey<String>('member-row-${member.userId}'),
            member: member,
            onTap: canChangeRoles ? () => _open(member) : null,
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        const SizedBox(height: AppSpacing.xs),
        if (canEditTeam)
          Center(
            child: AppLinkButton(
              key: const ValueKey<String>('team-settings-link'),
              label: l10n.teams_settingsTitle,
              onPressed: () =>
                  context.pushTo<void>(RouteNames.teamSettings(widget.teamId)),
            ),
          ),
        Center(
          child: AppLinkButton(
            key: const ValueKey<String>('team-roles-info-link'),
            label: l10n.teams_rolesInfoTitle,
            onPressed: () => context.pushTo<void>(RouteNames.rolesInfo),
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tandem/core/domain/models/team_member_view_model.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/network/error_messages.dart';
import 'package:tandem/core/permissions/permission.dart';
import 'package:tandem/core/permissions/role_permissions.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';
import 'package:tandem/core/widgets/app_button.dart';
import 'package:tandem/core/widgets/info_banner.dart';
import 'package:tandem/core/widgets/loading_skeleton.dart';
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
class TeamAndRolesScreen extends ConsumerStatefulWidget {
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
  ConsumerState<TeamAndRolesScreen> createState() => _TeamAndRolesScreenState();
}

class _TeamAndRolesScreenState extends ConsumerState<TeamAndRolesScreen> {
  bool _showAdminHint = false;

  TeamMembersController get _controller =>
      ref.read(teamMembersControllerProvider(widget.teamId).notifier);

  Future<void> _open(TeamMemberView member) async {
    if (member.isLastAdmin) {
      final chose = await showLastAdminGuardSheet(context);
      if (!mounted) return;
      if (chose ?? false) setState(() => _showAdminHint = true);
      return;
    }
    final outcome = await showChangeRoleSheet(
      context: context,
      teamId: widget.teamId,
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
          teamId: widget.teamId,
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
      await _controller.reload();
    } on Object {
      // Keep showing what is already loaded.
    }
  }

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(RouteNames.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final members = ref.watch(teamMembersControllerProvider(widget.teamId));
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
          error: (error, _) => TeamsLoadError(
            message: error is ApiError ? apiErrorMessage(l10n, error) : null,
            onRetry: () =>
                ref.invalidate(teamMembersControllerProvider(widget.teamId)),
            secondary: AppLinkButton(
              label: l10n.teams_switcherTitle,
              onPressed: () => context.go(RouteNames.teamSwitcher),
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
                onPressed: () => context.push(RouteNames.invite(widget.teamId)),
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
                  context.push(RouteNames.teamSettings(widget.teamId)),
            ),
          ),
        Center(
          child: AppLinkButton(
            key: const ValueKey<String>('team-roles-info-link'),
            label: l10n.teams_rolesInfoTitle,
            onPressed: () => context.push(RouteNames.rolesInfo),
          ),
        ),
      ],
    );
  }
}

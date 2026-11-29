import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tandem/core/domain/models/team_member_view_model.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/network/error_messages.dart';
import 'package:tandem/core/permissions/role.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';
import 'package:tandem/core/widgets/app_bottom_sheet.dart';
import 'package:tandem/core/widgets/app_button.dart';
import 'package:tandem/core/widgets/app_text.dart';
import 'package:tandem/core/widgets/info_banner.dart';
import 'package:tandem/features/teams/presentation/state/team_members_controller.dart';
import 'package:tandem/features/teams/presentation/widgets/member_action_outcome.dart';
import 'package:tandem/features/teams/presentation/widgets/role_option_tile.dart';

/// Screen 014 (Arabic: 100): "Role for {name}". Three roles with what each can
/// do, "Save role", and "Remove from team" (not offered for yourself: nobody
/// removes themselves in v1).
///
/// It saves the role itself, so the button can show progress and a network
/// failure can be shown without closing the sheet. Returns how it ended, or
/// null when it was dismissed.
Future<MemberActionOutcome?> showChangeRoleSheet({
  required BuildContext context,
  required String teamId,
  required TeamMemberView member,
}) {
  return showAppSheet<MemberActionOutcome>(
    context: context,
    builder: (_) => _ChangeRoleContent(teamId: teamId, member: member),
  );
}

class _ChangeRoleContent extends ConsumerStatefulWidget {
  const _ChangeRoleContent({required this.teamId, required this.member});

  final String teamId;
  final TeamMemberView member;

  @override
  ConsumerState<_ChangeRoleContent> createState() => _ChangeRoleContentState();
}

class _ChangeRoleContentState extends ConsumerState<_ChangeRoleContent> {
  late Role _selected = widget.member.role;
  bool _saving = false;
  ApiError? _error;

  Future<void> _save() async {
    if (_saving || _selected == widget.member.role) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(teamMembersControllerProvider(widget.teamId).notifier)
          .changeRole(memberId: widget.member.userId, role: _selected);
      if (!mounted) return;
      Navigator.of(context).pop(MemberActionOutcome.roleChanged);
    } on ApiError catch (error) {
      if (!mounted) return;
      final outcome = switch (error.kind) {
        ApiErrorKind.lastAdmin => MemberActionOutcome.lastAdmin,
        ApiErrorKind.notFound => MemberActionOutcome.stale,
        ApiErrorKind.forbidden => MemberActionOutcome.forbidden,
        _ => null,
      };
      if (outcome != null) {
        Navigator.of(context).pop(outcome);
        return;
      }
      setState(() {
        _saving = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final type = context.type;
    final member = widget.member;
    final error = _error;
    final changed = _selected != member.role;
    final losesAdmin =
        member.isCurrentUser && member.role == Role.admin && changed;

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            header: true,
            child: AppText(
              l10n.teams_changeRoleTitleNamed(member.fullName),
              style: type.heading(type.lg),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          for (final role in Role.values) ...<Widget>[
            RoleOptionTile(
              key: ValueKey<String>('role-option-${role.apiValue}'),
              role: role,
              selected: role == _selected,
              onTap: _saving ? null : () => setState(() => _selected = role),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          if (losesAdmin) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            InfoBanner(
              key: const ValueKey<String>('change-role-self-note'),
              text: l10n.teams_changeRoleSelfNote,
              icon: Icons.info_outline,
            ),
          ],
          if (error != null) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            InfoBanner(
              key: const ValueKey<String>('change-role-error'),
              text: apiErrorMessage(l10n, error),
              icon: Icons.info_outline,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          AppButton(
            key: const ValueKey<String>('change-role-save'),
            label: l10n.teams_changeRoleAction,
            isLoading: _saving,
            onPressed: changed && !_saving ? _save : null,
          ),
          if (!member.isCurrentUser) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            Center(
              child: AppLinkButton(
                key: const ValueKey<String>('change-role-remove'),
                label: l10n.teams_removeFromTeam,
                onPressed: _saving
                    ? null
                    : () =>
                          Navigator.of(context)
                              .pop(MemberActionOutcome.removeRequested),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

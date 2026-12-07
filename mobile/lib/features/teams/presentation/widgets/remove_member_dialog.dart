import 'package:flutter/material.dart';
import 'package:tandem/core/domain/models/team_member_view_model.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/network/error_messages.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';
import 'package:tandem/core/widgets/app_bottom_sheet.dart';
import 'package:tandem/core/widgets/app_button.dart';
import 'package:tandem/core/widgets/app_text.dart';
import 'package:tandem/core/widgets/info_banner.dart';
import 'package:tandem/features/teams/presentation/state/team_members_controller.dart';
import 'package:tandem/features/teams/presentation/widgets/member_action_outcome.dart';

/// Screen 051 (Arabic: 104): "Remove {name} from the team?". The safe answer,
/// "Keep in team", is the primary button. The sheet says that the person's
/// tasks are kept.
///
/// It does the removal itself, so the button can show progress and a network
/// failure can be shown without closing the sheet. Returns how it ended
/// ([MemberActionOutcome.removed], or an outcome the screen must handle), or
/// null when the person kept the member or dismissed the sheet.
Future<MemberActionOutcome?> showRemoveMemberSheet({
  required BuildContext context,
  required TeamMembersCubit cubit,
  required TeamMemberView member,
}) {
  return showAppSheet<MemberActionOutcome>(
    context: context,
    builder: (_) => _RemoveMemberContent(cubit: cubit, member: member),
  );
}

class _RemoveMemberContent extends StatefulWidget {
  const _RemoveMemberContent({required this.cubit, required this.member});

  final TeamMembersCubit cubit;
  final TeamMemberView member;

  @override
  State<_RemoveMemberContent> createState() => _RemoveMemberContentState();
}

class _RemoveMemberContentState extends State<_RemoveMemberContent> {
  bool _removing = false;
  ApiError? _error;

  Future<void> _remove() async {
    if (_removing) return;
    setState(() {
      _removing = true;
      _error = null;
    });
    try {
      await widget.cubit.removeMember(memberId: widget.member.userId);
      if (!mounted) return;
      Navigator.of(context).pop(MemberActionOutcome.removed);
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
        _removing = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final type = context.type;
    final error = _error;
    final name = widget.member.fullName;

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            header: true,
            child: AppText(
              l10n.teams_removeTitleNamed(name),
              style: type.heading(type.lg),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppText(l10n.teams_removeBodyThisTeam(name), style: type.caption()),
          const SizedBox(height: AppSpacing.xs),
          Text(l10n.teams_removeTasksKept, style: type.caption()),
          if (error != null) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            InfoBanner(
              key: const ValueKey<String>('remove-member-error'),
              text: apiErrorMessage(l10n, error),
              icon: Icons.info_outline,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          AppButton(
            key: const ValueKey<String>('remove-member-keep'),
            label: l10n.teams_removeKeepInTeam,
            onPressed: _removing ? null : () => Navigator.of(context).pop(),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            key: const ValueKey<String>('remove-member-confirm'),
            label: l10n.teams_removeFromTeam,
            variant: AppButtonVariant.secondary,
            isLoading: _removing,
            onPressed: _removing ? null : _remove,
          ),
        ],
      ),
    );
  }
}

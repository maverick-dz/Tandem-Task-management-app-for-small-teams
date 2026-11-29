import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/network/error_messages.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';
import 'package:tandem/core/widgets/app_button.dart';
import 'package:tandem/core/widgets/info_banner.dart';
import 'package:tandem/features/teams/presentation/state/join_team_controller.dart';
import 'package:tandem/features/teams/presentation/widgets/ltr_text_field.dart';
import 'package:tandem/features/teams/presentation/widgets/teams_page.dart';

/// Screen 018 (Arabic: 074): join a team with a six-character code, or by
/// pasting the invite link.
///
/// The code field wins when both have text. A badly formed code and an unknown
/// one show the same message. After joining, the new team is the active one
/// and the "You joined" screen opens.
class JoinTeamScreen extends ConsumerStatefulWidget {
  const JoinTeamScreen({super.key});

  @override
  ConsumerState<JoinTeamScreen> createState() => _JoinTeamScreenState();
}

class _JoinTeamScreenState extends ConsumerState<JoinTeamScreen> {
  final TextEditingController _code = TextEditingController();
  final TextEditingController _link = TextEditingController();
  final FocusNode _linkFocus = FocusNode();

  @override
  void dispose() {
    _code.dispose();
    _link.dispose();
    _linkFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final joined = await ref
        .read(joinTeamControllerProvider.notifier)
        .submit(code: _code.text, link: _link.text);
    if (joined == null || !mounted) return;
    context.go(RouteNames.joinedTeam(joined.id));
  }

  String? _issueText(JoinTeamState state, {required bool forLink}) {
    final issue = state.codeIssue;
    if (issue == null || state.issueOnLink != forLink) return null;
    final l10n = context.l10n;
    return switch (issue) {
      JoinCodeIssue.invalid => l10n.teams_codeInvalid,
      JoinCodeIssue.alreadyMember => l10n.teams_alreadyMember,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = ref.watch(joinTeamControllerProvider);
    final controller = ref.read(joinTeamControllerProvider.notifier);
    final error = state.error;

    return TeamsPage(
      title: l10n.teams_joinTitle,
      subtitle: l10n.teams_joinSubtitle,
      // Arriving by "replace" from team setup leaves nothing to pop: go back to
      // setup, so there is never a dead end.
      onBack: () {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(RouteNames.teamSetup);
        }
      },
      actions: <Widget>[
        AppButton(
          label: l10n.teams_joinAction,
          onPressed: state.submitting ? null : _submit,
          isLoading: state.submitting,
        ),
      ],
      children: <Widget>[
        if (error != null) ...<Widget>[
          InfoBanner(
            key: const ValueKey<String>('join-banner'),
            text: apiErrorMessage(l10n, error),
            icon: Icons.info_outline,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        // Keys keep each field's state when the banner above appears or goes.
        LtrTextField(
          key: const ValueKey<String>('join-code'),
          label: l10n.teams_joinCodeLabel,
          hint: l10n.teams_joinCodeHint,
          controller: _code,
          enabled: !state.submitting,
          textCapitalization: TextCapitalization.characters,
          textInputAction: TextInputAction.next,
          errorText: _issueText(state, forLink: false),
          onChanged: (_) => controller.clearMessages(),
          onSubmitted: (_) => _linkFocus.requestFocus(),
        ),
        const SizedBox(height: AppSpacing.md),
        Center(
          key: const ValueKey<String>('join-or'),
          child: Text(l10n.teams_joinOr, style: context.type.caption()),
        ),
        const SizedBox(height: AppSpacing.md),
        LtrTextField(
          key: const ValueKey<String>('join-link'),
          label: l10n.teams_joinLinkLabel,
          hint: l10n.teams_joinLinkHint,
          controller: _link,
          focusNode: _linkFocus,
          enabled: !state.submitting,
          keyboardType: TextInputType.url,
          textInputAction: TextInputAction.done,
          errorText: _issueText(state, forLink: true),
          onChanged: (_) => controller.clearMessages(),
          onSubmitted: (_) => _submit(),
        ),
      ],
    );
  }
}

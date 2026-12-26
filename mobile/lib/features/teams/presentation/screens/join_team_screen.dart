import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/network/error_messages.dart';
import 'package:tandem/core/router/navigation.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';
import 'package:tandem/core/widgets/app_button.dart';
import 'package:tandem/core/widgets/info_banner.dart';
import 'package:tandem/features/teams/data/team_repository.dart';
import 'package:tandem/features/teams/presentation/state/join_team_controller.dart';
import 'package:tandem/features/teams/presentation/state/my_teams_controller.dart';
import 'package:tandem/features/teams/presentation/widgets/ltr_text_field.dart';
import 'package:tandem/features/teams/presentation/widgets/teams_page.dart';
import 'package:tandem/core/router/pending_invite.dart';

/// Screen 018 (Arabic: 074): join a team with a six-character code, or by
/// pasting the invite link.
///
/// The code field wins when both have text. A badly formed code and an unknown
/// one show the same message. After joining, the new team is the active one
/// and the "You joined" screen opens.
class JoinTeamScreen extends StatelessWidget {
  const JoinTeamScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<JoinTeamCubit>(
      create: (context) => JoinTeamCubit(
        repository: context.read<TeamRepository>(),
        authCubit: context.read<AuthCubit>(),
        activeTeamCubit: context.read<ActiveTeamCubit>(),
        myTeamsCubit: context.read<MyTeamsCubit>(),
      ),
      child: const _JoinTeamView(),
    );
  }
}

class _JoinTeamView extends StatefulWidget {
  const _JoinTeamView();

  @override
  State<_JoinTeamView> createState() => _JoinTeamViewState();
}

class _JoinTeamViewState extends State<_JoinTeamView> {
  final TextEditingController _code = TextEditingController();
  final TextEditingController _link = TextEditingController();
  final FocusNode _linkFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _code.text = PendingInvite.take() ?? '';
  }

  @override
  void dispose() {
    _code.dispose();
    _link.dispose();
    _linkFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final joined = await context.read<JoinTeamCubit>().submit(
      code: _code.text,
      link: _link.text,
    );
    if (joined == null || !mounted) return;
    await context.goTo<void>(RouteNames.joinedTeam(joined.id));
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
    final cubit = context.watch<JoinTeamCubit>();
    final state = cubit.state;
    final error = state.error;

    return TeamsPage(
      title: l10n.teams_joinTitle,
      subtitle: l10n.teams_joinSubtitle,
      // Arriving by "replace" from team setup leaves nothing to pop: go back to
      // setup, so there is never a dead end.
      onBack: () {
        if (context.canGoBack()) {
          context.goBack<void>();
        } else {
          context.goTo<void>(RouteNames.teamSetup);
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
          onChanged: (_) => cubit.clearMessages(),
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
          onChanged: (_) => cubit.clearMessages(),
          onSubmitted: (_) => _submit(),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/network/error_messages.dart';
import 'package:tandem/core/router/navigation.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';
import 'package:tandem/core/widgets/app_button.dart';
import 'package:tandem/core/widgets/app_text.dart';
import 'package:tandem/core/widgets/loading_skeleton.dart';
import 'package:tandem/features/teams/data/team_repository.dart';
import 'package:tandem/features/teams/presentation/state/team_invite_provider.dart';
import 'package:tandem/features/teams/presentation/widgets/invite_copy_card.dart';
import 'package:tandem/features/teams/presentation/widgets/teams_load_error.dart';
import 'package:tandem/features/teams/presentation/widgets/teams_page.dart';

/// Screen 019 (Arabic: 076): the share link and the six-character code of a
/// team. Only an Admin (`manage_members`) gets here: the route guard sends
/// everyone else to Team and roles, and the repository refuses them too.
///
/// There is no system share sheet (`share_plus` is not a dependency), so
/// "Share the link" copies the link, the same as the copy button beside it.
class InviteMembersScreen extends StatelessWidget {
  const InviteMembersScreen({required this.teamId, super.key});

  final String teamId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<TeamInviteCubit>(
      create: (context) => TeamInviteCubit(
        teamId: teamId,
        repository: context.read<TeamRepository>(),
        authCubit: context.read<AuthCubit>(),
      ),
      child: _InviteMembersView(teamId: teamId),
    );
  }
}

class _InviteMembersView extends StatelessWidget {
  const _InviteMembersView({required this.teamId});

  final String teamId;

  void _goBack(BuildContext context) {
    if (context.canGoBack()) {
      context.goBack<void>();
    } else {
      context.goTo<void>(RouteNames.teamMembers(teamId));
    }
  }

  Future<void> _copy(BuildContext context, String text, String done) async {
    // Read before the await: the context may be gone afterwards.
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: text));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(done)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.watch<TeamInviteCubit>();
    final invite = cubit.state;
    final data = invite.value;
    final link = data == null ? null : inviteLinkFor(data.code);

    return TeamsPage(
      title: l10n.teams_inviteTitle,
      onBack: () => _goBack(context),
      actions: <Widget>[
        if (link != null)
          AppButton(
            key: const ValueKey<String>('invite-share'),
            label: l10n.teams_inviteShareLink,
            icon: Icons.link_rounded,
            onPressed: () => _copy(context, link, l10n.teams_inviteLinkCopied),
          ),
      ],
      children: <Widget>[
        invite.when(
          loading: () => const LoadingSkeleton(rows: 2),
          error: (error) => TeamsLoadError(
            message: error is ApiError ? apiErrorMessage(l10n, error) : null,
            onRetry: cubit.load,
            secondary: AppLinkButton(
              label: l10n.teams_membersTitle,
              onPressed: () =>
                  context.goTo<void>(RouteNames.teamMembers(teamId)),
            ),
          ),
          data: (invite) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              InviteCopyCard(
                key: const ValueKey<String>('invite-link-card'),
                copyKey: const ValueKey<String>('invite-copy-link'),
                label: l10n.teams_inviteLinkLabel,
                value: inviteLinkFor(invite.code),
                copyLabel: l10n.teams_inviteCopyLink,
                onCopy: () => _copy(
                  context,
                  inviteLinkFor(invite.code),
                  l10n.teams_inviteLinkCopied,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              InviteCopyCard(
                key: const ValueKey<String>('invite-code-card'),
                copyKey: const ValueKey<String>('invite-copy-code'),
                label: l10n.teams_inviteCodeLabel,
                value: inviteCodeSpaced(invite.code),
                copyLabel: l10n.teams_inviteCopy,
                // The code is copied without the space.
                onCopy: () =>
                    _copy(context, invite.code, l10n.teams_inviteCopied),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppText(l10n.teams_inviteNote, style: context.type.caption()),
            ],
          ),
        ),
      ],
    );
  }
}

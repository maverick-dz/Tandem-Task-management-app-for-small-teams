import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/models/team_with_role_model.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/network/error_messages.dart';
import 'package:tandem/core/permissions/role.dart';
import 'package:tandem/core/router/navigation.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/theme/app_colors.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';
import 'package:tandem/core/widgets/app_button.dart';
import 'package:tandem/core/widgets/app_scaffold.dart';
import 'package:tandem/core/widgets/app_text.dart';
import 'package:tandem/core/widgets/loading_skeleton.dart';
import 'package:tandem/features/teams/data/team_repository.dart';
import 'package:tandem/features/teams/presentation/state/joined_team_provider.dart';
import 'package:tandem/features/teams/presentation/widgets/team_labels.dart';
import 'package:tandem/features/teams/presentation/widgets/teams_load_error.dart';
import 'package:tandem/features/teams/presentation/widgets/teams_page.dart';

/// Screen 045 (Arabic: 075): "You joined {team}". There is no back button: the
/// join form is behind the person now. "See the team" opens Team and roles.
class JoinedTeamScreen extends StatelessWidget {
  const JoinedTeamScreen({required this.teamId, super.key});

  final String teamId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<JoinedTeamCubit>(
      create: (context) => JoinedTeamCubit(
        teamId: teamId,
        repository: context.read<TeamRepository>(),
        authCubit: context.read<AuthCubit>(),
      ),
      child: const _JoinedTeamView(),
    );
  }
}

class _JoinedTeamView extends StatelessWidget {
  const _JoinedTeamView();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.watch<JoinedTeamCubit>();
    final joined = cubit.state;

    return joined.when(
      loading: () =>
          const AppScaffold(body: Center(child: LoadingSkeleton(rows: 1))),
      // No heading here: "Your teams" is the link out, and a second copy of
      // the same words as a title would be confusing.
      error: (error) => AppScaffold(
        body: Align(
          alignment: AlignmentDirectional.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: TeamsPage.maxContentWidth,
            ),
            child: Center(
              child: SingleChildScrollView(
                child: TeamsLoadError(
                  message: error is ApiError
                      ? apiErrorMessage(l10n, error)
                      : null,
                  onRetry: cubit.load,
                  secondary: AppLinkButton(
                    label: l10n.teams_switcherTitle,
                    onPressed: () =>
                        context.goTo<void>(RouteNames.teamSwitcher),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      data: (team) => _Joined(team: team),
    );
  }
}

class _Joined extends StatelessWidget {
  const _Joined({required this.team});

  final TeamWithRole team;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final type = context.type;
    final roleName = teamRoleLabel(l10n, team.role);
    // The design copy is for a Member, which is what joining by code makes
    // someone. Any other role gets the general sentence.
    final note = team.role == Role.member
        ? l10n.teams_joinedMemberNote
        : l10n.teams_joinedBody(team.name, roleName);

    return TeamsPage(
      centered: true,
      title: l10n.teams_joinedHeading(team.name),
      leading: const _JoinedIcon(),
      actions: <Widget>[
        AppButton(
          label: l10n.teams_joinedSeeTeam,
          onPressed: () => context.goTo<void>(RouteNames.teamMembers(team.id)),
        ),
      ],
      children: <Widget>[
        Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.accentSoft,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xxs,
              ),
              child: Text(roleName, style: type.bodyMedium()),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppText(note, style: type.caption(), textAlign: TextAlign.center),
      ],
    );
  }
}

class _JoinedIcon extends StatelessWidget {
  const _JoinedIcon();

  @override
  Widget build(BuildContext context) {
    return const ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.accentSoft,
        ),
        child: SizedBox(
          width: 64,
          height: 64,
          child: Icon(Icons.group_outlined, size: 30, color: AppColors.ink),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/models/team_with_role_model.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/network/error_messages.dart';
import 'package:tandem/core/permissions/permission.dart';
import 'package:tandem/core/permissions/role_permissions.dart';
import 'package:tandem/core/router/navigation.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/widgets/app_button.dart';
import 'package:tandem/core/widgets/app_text_field.dart';
import 'package:tandem/core/widgets/info_banner.dart';
import 'package:tandem/core/widgets/loading_skeleton.dart';
import 'package:tandem/features/teams/data/team_repository.dart';
import 'package:tandem/features/teams/presentation/state/joined_team_provider.dart';
import 'package:tandem/features/teams/presentation/state/my_teams_controller.dart';
import 'package:tandem/features/teams/presentation/state/team_settings_controller.dart';
import 'package:tandem/features/teams/presentation/widgets/teams_load_error.dart';
import 'package:tandem/features/teams/presentation/widgets/teams_page.dart';
import 'package:tandem/features/teams/presentation/widgets/teams_snack.dart';

/// Screen 046 (Arabic: 105): rename the team. Only an Admin (`manage_team`)
/// gets here; the route guard and the repository both check.
///
/// The design also shows "Leave team" and "Delete team". They are left out on
/// purpose: leaving, archiving and deleting are not in version 1 (contract
/// U-14), and the repository has no such operations. See the batch notes.
class TeamSettingsScreen extends StatelessWidget {
  const TeamSettingsScreen({required this.teamId, super.key});

  final String teamId;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<JoinedTeamCubit>(
          create: (context) => JoinedTeamCubit(
            teamId: teamId,
            repository: context.read<TeamRepository>(),
            authCubit: context.read<AuthCubit>(),
          ),
        ),
        BlocProvider<TeamSettingsCubit>(
          create: (context) => TeamSettingsCubit(
            teamId: teamId,
            repository: context.read<TeamRepository>(),
            authCubit: context.read<AuthCubit>(),
            myTeamsCubit: context.read<MyTeamsCubit>(),
          ),
        ),
      ],
      child: _TeamSettingsView(teamId: teamId),
    );
  }
}

class _TeamSettingsView extends StatelessWidget {
  const _TeamSettingsView({required this.teamId});

  final String teamId;

  void _goBack(BuildContext context) {
    if (context.canGoBack()) {
      context.goBack<void>();
    } else {
      context.goTo<void>(RouteNames.teamMembers(teamId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.watch<JoinedTeamCubit>();
    final team = cubit.state;

    return team.when(
      loading: () => TeamsPage(
        title: l10n.teams_settingsTitle,
        onBack: () => _goBack(context),
        actions: const <Widget>[],
        children: const <Widget>[LoadingSkeleton(rows: 1)],
      ),
      error: (error) => TeamsPage(
        title: l10n.teams_settingsTitle,
        onBack: () => _goBack(context),
        actions: const <Widget>[],
        children: <Widget>[
          TeamsLoadError(
            message: error is ApiError ? apiErrorMessage(l10n, error) : null,
            onRetry: cubit.load,
            secondary: AppLinkButton(
              label: l10n.teams_switcherTitle,
              onPressed: () => context.goTo<void>(RouteNames.teamSwitcher),
            ),
          ),
        ],
      ),
      data: (team) => _SettingsForm(
        // A new team (or a new name after a save) must not keep an old text.
        key: ValueKey<String>('settings-form-$teamId'),
        team: team,
        onBack: () => _goBack(context),
      ),
    );
  }
}

class _SettingsForm extends StatefulWidget {
  const _SettingsForm({required this.team, required this.onBack, super.key});

  final TeamWithRole team;
  final VoidCallback onBack;

  @override
  State<_SettingsForm> createState() => _SettingsFormState();
}

class _SettingsFormState extends State<_SettingsForm> {
  late final TextEditingController _name = TextEditingController(
    text: widget.team.name,
  );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final saved = await context.read<TeamSettingsCubit>().save(
      name: _name.text,
      purpose: widget.team.team.purpose,
    );
    if (saved == null || !mounted) return;
    showTeamsSnack(context, context.l10n.teams_settingsSaved);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.watch<TeamSettingsCubit>();
    final state = cubit.state;
    final allowed = can(widget.team.role, Permission.manageTeam);
    final error = state.error;

    return TeamsPage(
      title: l10n.teams_settingsTitle,
      onBack: widget.onBack,
      actions: <Widget>[
        if (allowed)
          AppButton(
            key: const ValueKey<String>('team-settings-save'),
            label: l10n.teams_settingsSave,
            onPressed: state.submitting ? null : _save,
            isLoading: state.submitting,
          ),
      ],
      children: <Widget>[
        if (!allowed)
          InfoBanner(
            key: const ValueKey<String>('team-settings-not-allowed'),
            text: l10n.teams_notAllowed,
            icon: Icons.info_outline,
          )
        else ...<Widget>[
          if (error != null) ...<Widget>[
            InfoBanner(
              key: const ValueKey<String>('team-settings-banner'),
              text: apiErrorMessage(l10n, error),
              icon: Icons.info_outline,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          AppTextField(
            key: const ValueKey<String>('team-settings-name'),
            label: l10n.teams_teamNameLabel,
            hint: l10n.teams_teamNameHint,
            controller: _name,
            enabled: !state.submitting,
            textInputAction: TextInputAction.done,
            errorText: state.nameIssue == null
                ? null
                : l10n.teams_errorNameInvalid,
            onChanged: (_) => cubit.clearMessages(),
          ),
        ],
      ],
    );
  }
}

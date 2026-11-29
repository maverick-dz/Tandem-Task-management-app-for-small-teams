import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/domain/models/team_with_role_model.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/network/error_messages.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/theme/app_colors.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';
import 'package:tandem/core/widgets/loading_skeleton.dart';
import 'package:tandem/features/teams/presentation/state/my_teams_controller.dart';
import 'package:tandem/features/teams/presentation/widgets/team_switcher_row.dart';
import 'package:tandem/features/teams/presentation/widgets/teams_load_error.dart';
import 'package:tandem/features/teams/presentation/widgets/teams_page.dart';

/// Screen 020 (Arabic: 079): the person's teams. Tapping one makes it the
/// active team and opens home. The last row creates or joins another team.
///
/// The list is loaded again when the screen opens, so a role that changed
/// since the last load is shown (and the active team picks it up). If that
/// refresh fails, the list already on screen stays.
class TeamSwitcherScreen extends ConsumerStatefulWidget {
  const TeamSwitcherScreen({super.key});

  @override
  ConsumerState<TeamSwitcherScreen> createState() => _TeamSwitcherScreenState();
}

class _TeamSwitcherScreenState extends ConsumerState<TeamSwitcherScreen> {
  @override
  void initState() {
    super.initState();
    // A provider must not change while the tree builds: refresh afterwards.
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    try {
      await ref.read(myTeamsControllerProvider.notifier).reload();
    } on Object {
      // Keep showing what is already loaded.
    }
  }

  void _choose(TeamWithRole team) {
    ref.read(activeTeamProvider.notifier).select(team);
    context.go(RouteNames.home);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final teams = ref.watch(myTeamsControllerProvider);
    final activeId = ref.watch(activeTeamIdProvider);

    return TeamsPage(
      title: l10n.teams_switcherTitle,
      onBack: () {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(RouteNames.home);
        }
      },
      actions: const <Widget>[],
      children: <Widget>[
        teams.when(
          loading: () => const LoadingSkeleton(),
          error: (error, _) => TeamsLoadError(
            message: error is ApiError ? apiErrorMessage(l10n, error) : null,
            onRetry: () => ref.invalidate(myTeamsControllerProvider),
          ),
          data: (list) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (final team in list) ...<Widget>[
                TeamSwitcherRow(
                  key: ValueKey<String>('switcher-team-${team.id}'),
                  team: team,
                  selected: team.id == activeId,
                  onTap: () => _choose(team),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              _AddTeamRow(onTap: () => context.push(RouteNames.teamSetup)),
            ],
          ),
        ),
      ],
    );
  }
}

/// The last row: create or join another team.
class _AddTeamRow extends StatelessWidget {
  const _AddTeamRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = context.l10n.teams_switcherAddTeam;
    final radius = BorderRadius.circular(AppRadius.card);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: AppColors.rule),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: const ValueKey<String>('switcher-add-team'),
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
                    const Icon(Icons.add_rounded, size: 22),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(label, style: context.type.bodyMedium()),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/network/error_messages.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';
import 'package:tandem/core/widgets/app_button.dart';
import 'package:tandem/core/widgets/app_scaffold.dart';
import 'package:tandem/core/widgets/info_banner.dart';
import 'package:tandem/core/widgets/loading_skeleton.dart';
import 'package:tandem/features/teams/data/team_repository.dart';

/// Shown right after sign-in, while the person's teams load. The router cannot
/// decide "has a team" at once, so the guard sends team screens here first.
/// When the teams are known it goes to home, or to team setup if there are
/// none.
class TeamGateScreen extends ConsumerStatefulWidget {
  const TeamGateScreen({super.key});

  @override
  ConsumerState<TeamGateScreen> createState() => _TeamGateScreenState();
}

class _TeamGateScreenState extends ConsumerState<TeamGateScreen> {
  ApiError? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final user = ref.read(signedInUserProvider);
    if (user == null) return; // the guard sends signed-out people away
    if (_error != null) setState(() => _error = null);

    try {
      final teams = await ref
          .read(teamRepositoryProvider)
          .listMyTeams(userId: user.id);
      // An answer for a person who has since signed out or changed account is
      // thrown away.
      if (!mounted || ref.read(signedInUserProvider)?.id != user.id) return;
      ref.read(activeTeamProvider.notifier).resolve(teams);
      context.go(teams.isEmpty ? RouteNames.teamSetup : RouteNames.home);
    } on ApiError catch (error) {
      if (!mounted || ref.read(signedInUserProvider)?.id != user.id) return;
      setState(() => _error = error);
    } on Object {
      if (!mounted || ref.read(signedInUserProvider)?.id != user.id) return;
      setState(() => _error = const ApiError(kind: ApiErrorKind.unknown));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final error = _error;
    return AppScaffold(
      body: error == null
          ? Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                LoadingSkeleton(semanticsLabel: l10n.teams_gateLoading),
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.teams_gateLoading,
                  textAlign: TextAlign.center,
                  style: context.type.caption(),
                ),
              ],
            )
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                InfoBanner(
                  text: apiErrorMessage(l10n, error),
                  icon: Icons.info_outline,
                ),
                const SizedBox(height: AppSpacing.md),
                AppButton(label: l10n.common_retry, onPressed: _load),
              ],
            ),
    );
  }
}

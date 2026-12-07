import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/features/teams/presentation/screens/team_and_roles_screen.dart';

/// The Team tab: Team and roles of the active team, with no back button
/// because it is a tab (screen 013).
///
/// It follows the active team: switching teams shows the other team's members.
/// The guard only lets a person in once a team is active, so the empty case
/// is a moment during a change and draws nothing.
class TeamTab extends StatelessWidget {
  const TeamTab({super.key});

  @override
  Widget build(BuildContext context) {
    final teamId = context.select<ActiveTeamCubit, String?>(
      (c) => c.state.teamId,
    );
    if (teamId == null) return const SizedBox.shrink();
    return TeamAndRolesScreen(
      key: ValueKey<String>(teamId),
      teamId: teamId,
      isTab: true,
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/models/team_with_role_model.dart';
import 'package:tandem/features/teams/data/team_repository.dart';

/// One of the person's teams, by id, for the "You joined" screen (045).
///
/// Throws `notFound` when the person is not a member. It follows the signed-in
/// account, so one account never sees another's team.
///
/// No automatic retry (Riverpod 3 retries by default): the screen has its own
/// "Try again" button, and a silent retry would fight it.
final joinedTeamProvider = FutureProvider.autoDispose
    .family<TeamWithRole, String>((ref, teamId) async {
      final userId = ref.watch(signedInUserProvider.select((u) => u?.id));
      if (userId == null) {
        // Signed out: the router moves away. Nothing to load.
        return Future<TeamWithRole>.error(StateError('signed out'));
      }
      return ref
          .read(teamRepositoryProvider)
          .getTeam(userId: userId, teamId: teamId);
    }, retry: (_, _) => null);

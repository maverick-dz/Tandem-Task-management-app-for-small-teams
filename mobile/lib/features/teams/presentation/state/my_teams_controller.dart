import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/models/team_with_role_model.dart';
import 'package:tandem/features/teams/data/team_repository.dart';

/// The teams of the signed-in person, for the switcher and the screens that
/// list teams.
///
/// It rebuilds when the account changes, so one account never sees another's
/// teams. [build] only loads. [reload] loads again, stores the list and also
/// tells the active team (`resolve`), so the role and name there stay current.
/// It is not done in [build] because a provider must not change another one
/// while it initialises.
class MyTeamsController extends AsyncNotifier<List<TeamWithRole>> {
  int _epoch = 0;

  @override
  Future<List<TeamWithRole>> build() async {
    final userId = ref.watch(signedInUserProvider.select((u) => u?.id));
    _epoch++;
    if (userId == null) return const <TeamWithRole>[];
    return ref.read(teamRepositoryProvider).listMyTeams(userId: userId);
  }

  /// Loads the teams again. Throws `ApiError` on failure and leaves the
  /// current list as it was. An answer that arrives after sign-out or an
  /// account change is returned but not applied.
  Future<List<TeamWithRole>> reload() async {
    final userId = ref.read(signedInUserProvider)?.id;
    if (userId == null) return const <TeamWithRole>[];
    final epoch = _epoch;
    final teams = await ref
        .read(teamRepositoryProvider)
        .listMyTeams(userId: userId);
    if (!ref.mounted ||
        epoch != _epoch ||
        ref.read(signedInUserProvider)?.id != userId) {
      return teams;
    }
    state = AsyncData<List<TeamWithRole>>(teams);
    ref.read(activeTeamProvider.notifier).resolve(teams);
    return teams;
  }
}

/// No automatic retry (Riverpod 3 retries by default): the screens that show a
/// load failure have their own "Try again" button.
final myTeamsControllerProvider =
    AsyncNotifierProvider<MyTeamsController, List<TeamWithRole>>(
      MyTeamsController.new,
      retry: (_, _) => null,
    );

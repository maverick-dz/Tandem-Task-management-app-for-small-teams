import 'dart:async';

import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/models/team_with_role_model.dart';
import 'package:tandem/core/state/load_cubit.dart';
import 'package:tandem/features/teams/data/team_repository.dart';

/// One of the person's teams, by id, for the "You joined" (045) and team
/// settings (046) screens.
///
/// Throws `notFound` when the person is not a member. It follows the signed-in
/// account, so one account never sees another's team.
class JoinedTeamCubit extends LoadCubit<TeamWithRole> {
  JoinedTeamCubit({
    required this.teamId,
    required TeamRepository repository,
    required AuthCubit authCubit,
  }) : _repository = repository,
       _authCubit = authCubit,
       _lastUserId = authCubit.state.user?.id {
    track(
      authCubit.stream.listen((auth) {
        final nextUserId = auth.user?.id;
        if (nextUserId == _lastUserId) return;
        _lastUserId = nextUserId;
        if (!isClosed) unawaited(restart());
      }),
    );
    unawaited(load());
  }

  final String teamId;
  final TeamRepository _repository;
  final AuthCubit _authCubit;
  String? _lastUserId;

  @override
  Future<TeamWithRole> fetch() async {
    final userId = _authCubit.state.user?.id;
    if (userId == null) {
      // Signed out: the router moves away. Nothing to load.
      return Future<TeamWithRole>.error(StateError('signed out'));
    }
    return _repository.getTeam(userId: userId, teamId: teamId);
  }
}

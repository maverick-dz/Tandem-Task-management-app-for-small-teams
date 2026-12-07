import 'dart:async';

import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/models/team_with_role_model.dart';
import 'package:tandem/core/state/load_cubit.dart';
import 'package:tandem/features/teams/data/team_repository.dart';

/// The teams of the signed-in person, for the switcher and the screens that
/// list teams.
///
/// It restarts when the account changes, so one account never sees another's
/// teams. [load] only loads. [reload] loads again, stores the list and also
/// tells the active team (`resolve`), so the role and name there stay current.
class MyTeamsCubit extends LoadCubit<List<TeamWithRole>> {
  MyTeamsCubit({
    required TeamRepository repository,
    required AuthCubit authCubit,
    required ActiveTeamCubit activeTeamCubit,
  }) : _repository = repository,
       _authCubit = authCubit,
       _activeTeamCubit = activeTeamCubit,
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

  final TeamRepository _repository;
  final AuthCubit _authCubit;
  final ActiveTeamCubit _activeTeamCubit;
  String? _lastUserId;

  @override
  Future<List<TeamWithRole>> fetch() async {
    final userId = _authCubit.state.user?.id;
    if (userId == null) return const <TeamWithRole>[];
    return _repository.listMyTeams(userId: userId);
  }

  @override
  void onDataReloaded(List<TeamWithRole> data) {
    if (_authCubit.state.user?.id == null) return;
    _activeTeamCubit.resolve(data);
  }
}

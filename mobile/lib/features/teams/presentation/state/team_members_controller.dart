import 'dart:async';

import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/models/team_member_view_model.dart';
import 'package:tandem/core/permissions/role.dart';
import 'package:tandem/core/state/load_cubit.dart';
import 'package:tandem/core/state/load_state.dart';
import 'package:tandem/features/teams/data/team_repository.dart';
import 'package:tandem/features/teams/presentation/state/my_teams_controller.dart';

/// The members of one team (screen 013, Team and roles) and the two things an
/// Admin does to them: change a role, remove a member.
///
/// It follows the signed-in account, so one account never sees another's
/// list. After a change it loads the list again (no optimistic updates). A
/// change to the person's own role also refreshes their teams, so the active
/// team and the screens gated by it pick the new role up.
///
/// [changeRole] and [removeMember] throw `ApiError` and leave the list as it
/// was. The caller (a sheet) decides what each error means. A second call
/// while one is running is ignored.
class TeamMembersCubit extends LoadCubit<List<TeamMemberView>> {
  TeamMembersCubit({
    required this.teamId,
    required TeamRepository repository,
    required AuthCubit authCubit,
    required MyTeamsCubit myTeamsCubit,
  }) : _repository = repository,
       _authCubit = authCubit,
       _myTeamsCubit = myTeamsCubit,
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
  final MyTeamsCubit _myTeamsCubit;

  String? _lastUserId;
  bool _busy = false;

  @override
  Future<List<TeamMemberView>> fetch() async {
    final userId = _authCubit.state.user?.id;
    if (userId == null) return const <TeamMemberView>[];
    return _repository.listMembers(userId: userId, teamId: teamId);
  }

  Future<void> changeRole({
    required String memberId,
    required Role role,
  }) async {
    final userId = _authCubit.state.user?.id;
    if (userId == null || _busy) return;
    _busy = true;
    final startEpoch = epoch;
    try {
      await _repository.changeRole(
        userId: userId,
        teamId: teamId,
        memberId: memberId,
        role: role,
      );
      await _refreshAfterChange(
        startEpoch,
        userId,
        touchedSelf: memberId == userId,
      );
    } finally {
      _busy = false;
    }
  }

  Future<void> removeMember({required String memberId}) async {
    final userId = _authCubit.state.user?.id;
    if (userId == null || _busy) return;
    _busy = true;
    final startEpoch = epoch;
    try {
      await _repository.removeMember(
        userId: userId,
        teamId: teamId,
        memberId: memberId,
      );
      await _refreshAfterChange(startEpoch, userId, touchedSelf: false);
    } finally {
      _busy = false;
    }
  }

  /// The change itself worked. Failing to refresh afterwards must not look
  /// like a failed change, so errors here are swallowed: the next open of the
  /// screen loads the list again.
  Future<void> _refreshAfterChange(
    int startEpoch,
    String userId, {
    required bool touchedSelf,
  }) async {
    try {
      final members = await _repository.listMembers(
        userId: userId,
        teamId: teamId,
      );
      if (!_stale(startEpoch, userId)) {
        emit(LoadState<List<TeamMemberView>>.data(members));
      }
      if (touchedSelf && !_stale(startEpoch, userId)) {
        await _myTeamsCubit.reload();
      }
    } on Object {
      // Keep what is on screen.
    }
  }

  bool _stale(int startEpoch, String userId) =>
      isStale(startEpoch) || _authCubit.state.user?.id != userId;
}

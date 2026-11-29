import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/models/team_member_view_model.dart';
import 'package:tandem/core/permissions/role.dart';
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
class TeamMembersController extends AsyncNotifier<List<TeamMemberView>> {
  TeamMembersController(this.teamId);

  final String teamId;

  int _epoch = 0;
  bool _busy = false;

  @override
  Future<List<TeamMemberView>> build() async {
    final userId = ref.watch(signedInUserProvider.select((u) => u?.id));
    _epoch++;
    if (userId == null) return const <TeamMemberView>[];
    return ref
        .read(teamRepositoryProvider)
        .listMembers(userId: userId, teamId: teamId);
  }

  /// Loads the list again. Throws `ApiError` on failure and leaves the current
  /// list as it was. An answer that arrives after sign-out or an account
  /// change is returned but not applied.
  Future<List<TeamMemberView>> reload() async {
    final userId = ref.read(signedInUserProvider)?.id;
    if (userId == null) return const <TeamMemberView>[];
    final epoch = _epoch;
    final members = await ref
        .read(teamRepositoryProvider)
        .listMembers(userId: userId, teamId: teamId);
    if (_stale(epoch, userId)) return members;
    state = AsyncData<List<TeamMemberView>>(members);
    return members;
  }

  Future<void> changeRole({
    required String memberId,
    required Role role,
  }) async {
    final userId = ref.read(signedInUserProvider)?.id;
    if (userId == null || _busy) return;
    _busy = true;
    final epoch = _epoch;
    try {
      await ref
          .read(teamRepositoryProvider)
          .changeRole(
            userId: userId,
            teamId: teamId,
            memberId: memberId,
            role: role,
          );
      await _refreshAfterChange(epoch, userId, touchedSelf: memberId == userId);
    } finally {
      _busy = false;
    }
  }

  Future<void> removeMember({required String memberId}) async {
    final userId = ref.read(signedInUserProvider)?.id;
    if (userId == null || _busy) return;
    _busy = true;
    final epoch = _epoch;
    try {
      await ref
          .read(teamRepositoryProvider)
          .removeMember(userId: userId, teamId: teamId, memberId: memberId);
      await _refreshAfterChange(epoch, userId, touchedSelf: false);
    } finally {
      _busy = false;
    }
  }

  /// The change itself worked. Failing to refresh afterwards must not look
  /// like a failed change, so errors here are swallowed: the next open of the
  /// screen loads the list again.
  Future<void> _refreshAfterChange(
    int epoch,
    String userId, {
    required bool touchedSelf,
  }) async {
    try {
      final members = await ref
          .read(teamRepositoryProvider)
          .listMembers(userId: userId, teamId: teamId);
      if (!_stale(epoch, userId)) {
        state = AsyncData<List<TeamMemberView>>(members);
      }
      if (touchedSelf && !_stale(epoch, userId)) {
        await ref.read(myTeamsControllerProvider.notifier).reload();
      }
    } on Object {
      // Keep what is on screen.
    }
  }

  bool _stale(int epoch, String userId) =>
      !ref.mounted ||
      epoch != _epoch ||
      ref.read(signedInUserProvider)?.id != userId;
}

/// No automatic retry (Riverpod 3 retries by default): the screen has its own
/// "Try again" button.
final teamMembersControllerProvider = AsyncNotifierProvider.autoDispose
    .family<TeamMembersController, List<TeamMemberView>, String>(
      TeamMembersController.new,
      retry: (_, _) => null,
    );

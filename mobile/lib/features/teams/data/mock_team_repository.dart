import 'package:tandem/core/domain/enums/team_purpose.dart';
import 'package:tandem/core/domain/models/team_invite_model.dart';
import 'package:tandem/core/domain/models/team_member_view_model.dart';
import 'package:tandem/core/domain/models/team_model.dart';
import 'package:tandem/core/domain/models/team_with_role_model.dart';
import 'package:tandem/core/domain/validation/field_validators.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/mock_errors.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/core/mock/records/membership_record.dart';
import 'package:tandem/core/mock/records/team_record.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/permissions/permission.dart';
import 'package:tandem/core/permissions/role.dart';
import 'package:tandem/core/permissions/role_permissions.dart';
import 'package:tandem/features/teams/data/team_repository.dart';

/// The caller is unknown or no longer active. Only reachable in the prototype
/// when an id is stale, for example after the account was soft-deleted.
const ApiError _unauthenticated = ApiError(
  kind: ApiErrorKind.unauthenticated,
  code: 'UNAUTHENTICATED',
  statusCode: 401,
);

/// [TeamRepository] on the in-memory [MockStore].
///
/// Order inside each operation: the simulated network first (so a forced
/// failure changes nothing), then who is asking, then membership (`notFound`
/// for a stranger, so a team's existence is not revealed), then permission
/// (`forbidden`), then validation, then the real work.
///
/// The store enforces the data rules (unique invite codes, one membership per
/// person, the last-Admin rule at commit time). This class adds the rules about
/// who may do what.
class MockTeamRepository implements TeamRepository {
  MockTeamRepository({required MockStore store, required MockControls controls})
    : _store = store,
      _controls = controls;

  final MockStore _store;
  final MockControls _controls;

  @override
  Future<List<TeamWithRole>> listMyTeams({required String userId}) async {
    await _controls.simulate();
    _requireActiveUser(userId);
    return <TeamWithRole>[
      for (final entry in _store.teamsOf(userId))
        _teamWithRole(entry.team, entry.membership),
    ];
  }

  @override
  Future<TeamWithRole> getTeam({
    required String userId,
    required String teamId,
  }) async {
    await _controls.simulate();
    final me = _requireMember(userId, teamId);
    return _teamWithRole(me.team, me.membership);
  }

  @override
  Future<Team> createTeam({
    required String userId,
    required String name,
    required TeamPurpose purpose,
  }) async {
    await _controls.simulate();
    _requireActiveUser(userId);
    if (validateTeamName(name) != null) throw mockValidationError('name');
    final team = _store.createTeam(
      name: name,
      createdBy: userId,
      purpose: purpose,
    );
    return _toTeam(team);
  }

  @override
  Future<TeamWithRole> joinTeam({
    required String userId,
    required String inviteCode,
  }) async {
    await _controls.simulate();
    _requireActiveUser(userId);
    if (validateInviteCode(inviteCode) != null) throw mockInvalidInviteCode();
    final team = _store.findTeamByInviteCode(inviteCode);
    if (team == null) throw mockInvalidInviteCode();
    if (_store.findMembership(team.id, userId) != null) {
      throw mockAlreadyMember();
    }
    final membership = _store.addMember(team.id, userId);
    _store.recordMemberJoined(team.id, userId);
    return _teamWithRole(team, membership);
  }

  @override
  Future<List<TeamMemberView>> listMembers({
    required String userId,
    required String teamId,
  }) async {
    await _controls.simulate();
    final me = _requireMember(userId, teamId);
    _requirePermission(me.membership.role, Permission.viewTeam);
    final views = <TeamMemberView>[
      for (final membership in _store.membersOf(teamId))
        _memberView(membership, viewerId: userId),
    ];
    views.sort((a, b) {
      final byRole = a.role.index.compareTo(b.role.index);
      if (byRole != 0) return byRole;
      final byName = a.fullName.toLowerCase().compareTo(
        b.fullName.toLowerCase(),
      );
      return byName != 0 ? byName : a.userId.compareTo(b.userId);
    });
    return views;
  }

  @override
  Future<TeamMemberView> changeRole({
    required String userId,
    required String teamId,
    required String memberId,
    required Role role,
  }) async {
    await _controls.simulate();
    final me = _requireMember(userId, teamId);
    _requirePermission(me.membership.role, Permission.manageRoles);
    final updated = _store.changeRole(teamId, memberId, role);
    return _memberView(updated, viewerId: userId);
  }

  @override
  Future<void> removeMember({
    required String userId,
    required String teamId,
    required String memberId,
  }) async {
    await _controls.simulate();
    final me = _requireMember(userId, teamId);
    _requirePermission(me.membership.role, Permission.manageMembers);
    // Nobody removes themselves: there is no "leave team" in v1.
    if (memberId == userId) throw mockForbidden();
    _store.removeMember(teamId, memberId);
  }

  @override
  Future<TeamInvite> getInvite({
    required String userId,
    required String teamId,
  }) async {
    await _controls.simulate();
    final me = _requireMember(userId, teamId);
    _requirePermission(me.membership.role, Permission.manageMembers);
    return TeamInvite(teamId: teamId, code: me.team.inviteCode);
  }

  @override
  Future<Team> updateTeam({
    required String userId,
    required String teamId,
    required String name,
    required TeamPurpose purpose,
  }) async {
    await _controls.simulate();
    final me = _requireMember(userId, teamId);
    _requirePermission(me.membership.role, Permission.manageTeam);
    if (validateTeamName(name) != null) throw mockValidationError('name');
    return _toTeam(_store.updateTeam(teamId, name: name, purpose: purpose));
  }

  // --------------------------------------------------------------- helpers

  void _requireActiveUser(String userId) {
    final user = _store.findUser(userId);
    if (user == null || !user.isActive) throw _unauthenticated;
  }

  /// The team and membership of [userId], or `notFound` for a stranger, a
  /// deleted or archived team and an unknown id alike.
  ({TeamRecord team, MembershipRecord membership}) _requireMember(
    String userId,
    String teamId,
  ) {
    _requireActiveUser(userId);
    final team = _store.findTeam(teamId);
    final membership = _store.findMembership(teamId, userId);
    if (team == null || membership == null) throw mockNotFound();
    return (team: team, membership: membership);
  }

  void _requirePermission(Role role, Permission permission) {
    if (!can(role, permission)) throw mockForbidden();
  }

  Team _toTeam(TeamRecord team) => Team(
    id: team.id,
    name: team.name,
    purpose: team.purpose,
    createdAt: team.createdAt,
  );

  TeamWithRole _teamWithRole(TeamRecord team, MembershipRecord membership) =>
      TeamWithRole(
        team: _toTeam(team),
        role: membership.role,
        memberCount: _store.memberCount(team.id),
      );

  TeamMemberView _memberView(
    MembershipRecord membership, {
    required String viewerId,
  }) {
    final user = _store.findUser(membership.userId);
    if (user == null) throw mockNotFound();
    return TeamMemberView(
      userId: membership.userId,
      fullName: user.fullName,
      role: membership.role,
      joinedAt: membership.joinedAt,
      isCurrentUser: membership.userId == viewerId,
      isLastAdmin:
          membership.role == Role.admin &&
          _store.adminCount(membership.teamId) == 1,
    );
  }
}

import 'package:tandem/core/database/tables/sync_meta_table.dart';
import 'package:tandem/core/database/tables/team_members_local_table.dart';
import 'package:tandem/core/database/tables/teams_local_table.dart';
import 'package:tandem/core/domain/enums/team_purpose.dart';
import 'package:tandem/core/domain/models/team_invite_model.dart';
import 'package:tandem/core/domain/models/team_member_view_model.dart';
import 'package:tandem/core/domain/models/team_model.dart';
import 'package:tandem/core/domain/models/team_with_role_model.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/permissions/role.dart';
import 'package:tandem/features/teams/data/api_team_repository.dart';
import 'package:tandem/features/teams/data/team_repository.dart';

/// Read-through cached [TeamRepository] composing [TeamApiRepo] and local
/// SQLite tables (`teams_local`, `team_members_local`).
class TeamCachedRepo implements TeamRepository {
  TeamCachedRepo({
    TeamApiRepo? api,
    TeamsLocalTable? teamsTable,
    TeamMembersLocalTable? membersTable,
    SyncMetaTable? syncMetaTable,
  }) : _api = api ?? TeamApiRepo(),
       _teamsTable = teamsTable ?? TeamsLocalTable.getInstance(),
       _membersTable = membersTable ?? TeamMembersLocalTable.getInstance(),
       _syncMetaTable = syncMetaTable ?? SyncMetaTable.getInstance();

  final TeamApiRepo _api;
  final TeamsLocalTable _teamsTable;
  final TeamMembersLocalTable _membersTable;
  final SyncMetaTable _syncMetaTable;

  @override
  Future<List<TeamWithRole>> listMyTeams({required String userId}) async {
    try {
      final teams = await _api.listMyTeams(userId: userId);
      await _teamsTable.replaceAll(
        accountId: userId,
        items: <TeamLocalRecord>[
          for (final t in teams) TeamLocalRecord.fromDomain(userId, t),
        ],
      );
      try {
        await _teamsTable.pruneOrphans(
          accountId: userId,
          keepTeamIds: <String>[for (final t in teams) t.id],
        );
      } on Object {
        // best effort: a failed cleanup must never break loading teams
      }
      return teams;
    } on ApiError catch (error) {
      if (!error.isNetwork) rethrow;
      final synced = await _syncMetaTable.lastSyncedAt(
        accountId: userId,
        syncKey: _teamsTable.tableName,
      );
      if (synced == null) rethrow;
      return _teamsTable.listForAccount(userId);
    }
  }

  @override
  Future<TeamWithRole> getTeam({
    required String userId,
    required String teamId,
  }) async {
    try {
      final team = await _api.getTeam(userId: userId, teamId: teamId);
      await _teamsTable.insert(TeamLocalRecord.fromDomain(userId, team));
      return team;
    } on ApiError catch (error) {
      if (!error.isNetwork) rethrow;
      final cached = await _teamsTable.getById(teamId, accountId: userId);
      if (cached == null) rethrow;
      return cached.toDomain();
    }
  }

  @override
  Future<Team> createTeam({
    required String userId,
    required String name,
    required TeamPurpose purpose,
  }) async {
    final created = await _api.createTeam(
      userId: userId,
      name: name,
      purpose: purpose,
    );
    await _teamsTable.insert(
      TeamLocalRecord.fromDomain(
        userId,
        TeamWithRole(team: created, role: Role.admin, memberCount: 1),
      ),
    );
    return created;
  }

  @override
  Future<TeamWithRole> joinTeam({
    required String userId,
    required String inviteCode,
  }) async {
    final joined = await _api.joinTeam(userId: userId, inviteCode: inviteCode);
    await _teamsTable.insert(TeamLocalRecord.fromDomain(userId, joined));
    return joined;
  }

  @override
  Future<List<TeamMemberView>> listMembers({
    required String userId,
    required String teamId,
  }) async {
    try {
      final members = await _api.listMembers(userId: userId, teamId: teamId);
      await _membersTable.replaceAll(
        accountId: userId,
        extraWhere: 'team_id = ?',
        extraWhereArgs: <Object?>[teamId],
        syncKey: '${_membersTable.tableName}:$teamId',
        items: <TeamMemberLocalRecord>[
          for (final m in members)
            TeamMemberLocalRecord.fromDomain(
              accountId: userId,
              teamId: teamId,
              model: m,
            ),
        ],
      );
      return members;
    } on ApiError catch (error) {
      if (!error.isNetwork) rethrow;
      final synced = await _syncMetaTable.lastSyncedAt(
        accountId: userId,
        syncKey: '${_membersTable.tableName}:$teamId',
      );
      if (synced == null) rethrow;
      return _membersTable.listForTeam(accountId: userId, teamId: teamId);
    }
  }

  @override
  Future<TeamMemberView> changeRole({
    required String userId,
    required String teamId,
    required String memberId,
    required Role role,
  }) async {
    final updated = await _api.changeRole(
      userId: userId,
      teamId: teamId,
      memberId: memberId,
      role: role,
    );
    await _membersTable.insert(
      TeamMemberLocalRecord.fromDomain(
        accountId: userId,
        teamId: teamId,
        model: updated,
      ),
    );
    return updated;
  }

  @override
  Future<void> removeMember({
    required String userId,
    required String teamId,
    required String memberId,
  }) async {
    await _api.removeMember(userId: userId, teamId: teamId, memberId: memberId);
    await _membersTable.deleteWhere(
      where: 'account_id = ? AND team_id = ? AND user_id = ?',
      whereArgs: <Object?>[userId, teamId, memberId],
    );
  }

  @override
  Future<TeamInvite> getInvite({
    required String userId,
    required String teamId,
  }) => _api.getInvite(userId: userId, teamId: teamId);

  @override
  Future<Team> updateTeam({
    required String userId,
    required String teamId,
    required String name,
    required TeamPurpose purpose,
  }) async {
    final updated = await _api.updateTeam(
      userId: userId,
      teamId: teamId,
      name: name,
      purpose: purpose,
    );
    final existing = await _teamsTable.getById(teamId, accountId: userId);
    if (existing != null) {
      await _teamsTable.insert(
        TeamLocalRecord.fromDomain(
          userId,
          existing.toDomain().copyWith(team: updated),
        ),
      );
    }
    return updated;
  }
}

import 'package:tandem/core/data/dto/dto_parsers.dart';
import 'package:tandem/core/database/db_base_table.dart';
import 'package:tandem/core/domain/models/team_member_view_model.dart';
import 'package:tandem/core/permissions/role.dart';

class TeamMemberLocalRecord {
  const TeamMemberLocalRecord({
    required this.accountId,
    required this.teamId,
    required this.userId,
    required this.fullName,
    required this.role,
    required this.joinedAt,
  });

  factory TeamMemberLocalRecord.fromDomain({
    required String accountId,
    required String teamId,
    required TeamMemberView model,
  }) {
    return TeamMemberLocalRecord(
      accountId: accountId,
      teamId: teamId,
      userId: model.userId,
      fullName: model.fullName,
      role: model.role,
      joinedAt: model.joinedAt.toUtc(),
    );
  }

  final String accountId;
  final String teamId;
  final String userId;
  final String fullName;
  final Role role;
  final DateTime joinedAt;

  TeamMemberView toDomain({
    required String currentUserId,
    required bool isLastAdmin,
  }) => TeamMemberView(
    userId: userId,
    fullName: fullName,
    role: role,
    joinedAt: joinedAt,
    isCurrentUser: userId == currentUserId,
    isLastAdmin: role == Role.admin && isLastAdmin,
  );
}

class TeamMembersLocalTable extends DBBaseTable<TeamMemberLocalRecord> {
  TeamMembersLocalTable([super.database]);

  static TeamMembersLocalTable? _instance;

  static TeamMembersLocalTable getInstance() =>
      _instance ??= TeamMembersLocalTable();

  static void setInstance(TeamMembersLocalTable instance) {
    _instance = instance;
  }

  @override
  String get tableName => 'team_members_local';

  @override
  String get primaryKeyColumn => 'user_id';

  @override
  TeamMemberLocalRecord fromMap(Map<String, Object?> map) =>
      TeamMemberLocalRecord(
        accountId: map['account_id']! as String,
        teamId: map['team_id']! as String,
        userId: map['user_id']! as String,
        fullName: map['full_name']! as String,
        role: parseRole(map['role']),
        joinedAt: parseUtcDateTime(map['joined_at']),
      );

  @override
  Map<String, Object?> toMap(TeamMemberLocalRecord item) => <String, Object?>{
    'account_id': item.accountId,
    'team_id': item.teamId,
    'user_id': item.userId,
    'full_name': item.fullName,
    'role': item.role.apiValue,
    'joined_at': toUtcIso8601(item.joinedAt),
  };

  Future<List<TeamMemberView>> listForTeam({
    required String accountId,
    required String teamId,
  }) async {
    final rows = await getRecords(
      where: 'account_id = ? AND team_id = ?',
      whereArgs: <Object?>[accountId, teamId],
    );
    final admins = rows.where((r) => r.role == Role.admin).length;
    final views = <TeamMemberView>[
      for (final r in rows)
        r.toDomain(
          currentUserId: accountId,
          isLastAdmin: r.role == Role.admin && admins == 1,
        ),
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
}

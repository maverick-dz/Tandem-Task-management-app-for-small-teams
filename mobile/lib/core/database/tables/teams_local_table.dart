import 'package:tandem/core/data/dto/dto_parsers.dart';
import 'package:tandem/core/database/db_base_table.dart';
import 'package:tandem/core/database/local_database.dart';
import 'package:tandem/core/domain/enums/team_purpose.dart';
import 'package:tandem/core/domain/models/team_model.dart';
import 'package:tandem/core/domain/models/team_with_role_model.dart';
import 'package:tandem/core/permissions/role.dart';

class TeamLocalRecord {
  const TeamLocalRecord({
    required this.accountId,
    required this.id,
    required this.name,
    required this.purpose,
    required this.myRole,
    required this.memberCount,
    required this.createdAt,
  });

  factory TeamLocalRecord.fromDomain(String accountId, TeamWithRole model) {
    return TeamLocalRecord(
      accountId: accountId,
      id: model.team.id,
      name: model.team.name,
      purpose: model.team.purpose,
      myRole: model.role,
      memberCount: model.memberCount,
      createdAt: model.team.createdAt.toUtc(),
    );
  }

  final String accountId;
  final String id;
  final String name;
  final TeamPurpose purpose;
  final Role myRole;
  final int memberCount;
  final DateTime createdAt;

  TeamWithRole toDomain() => TeamWithRole(
    team: Team(id: id, name: name, purpose: purpose, createdAt: createdAt),
    role: myRole,
    memberCount: memberCount,
  );
}

class TeamsLocalTable extends DBBaseTable<TeamLocalRecord> {
  TeamsLocalTable([super.database]);

  static TeamsLocalTable? _instance;

  static TeamsLocalTable getInstance() => _instance ??= TeamsLocalTable();

  static void setInstance(TeamsLocalTable instance) {
    _instance = instance;
  }

  @override
  String get tableName => 'teams_local';

  @override
  TeamLocalRecord fromMap(Map<String, Object?> map) => TeamLocalRecord(
    accountId: map['account_id']! as String,
    id: map['id']! as String,
    name: map['name']! as String,
    purpose: parseTeamPurpose(map['purpose']),
    myRole: parseRole(map['my_role']),
    memberCount: (map['member_count']! as num).toInt(),
    createdAt: parseUtcDateTime(map['created_at']),
  );

  @override
  Map<String, Object?> toMap(TeamLocalRecord item) => <String, Object?>{
    'account_id': item.accountId,
    'id': item.id,
    'name': item.name,
    'purpose': item.purpose.apiValue,
    'my_role': item.myRole.apiValue,
    'member_count': item.memberCount,
    'created_at': toUtcIso8601(item.createdAt),
  };

  Future<List<TeamWithRole>> listForAccount(String accountId) async {
    final rows = await getRecords(
      where: 'account_id = ?',
      whereArgs: <Object?>[accountId],
      orderBy: 'created_at ASC, id ASC',
    );
    return <TeamWithRole>[for (final r in rows) r.toDomain()];
  }

  Future<bool> hasSynced(String accountId) async {
    final db = await LocalDatabase.getInstance().database;
    final rows = await db.query(
      'sync_meta',
      where: 'account_id = ? AND table_name = ?',
      whereArgs: <Object?>[accountId, tableName],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  /// Deletes cached tasks, members and their sync markers for every team of
  /// [accountId] that is not in [keepTeamIds] (the person left it, was
  /// removed, or the team was deleted).
  Future<void> pruneOrphans({
    required String accountId,
    required Iterable<String> keepTeamIds,
  }) async {
    final keep = keepTeamIds.toList();
    final database = await db;
    final marks = List<String>.filled(keep.length, '?').join(',');
    final notIn = keep.isEmpty ? '' : ' AND team_id NOT IN ($marks)';

    await database.transaction((txn) async {
      for (final table in const <String>['tasks_local', 'team_members_local']) {
        await txn.delete(
          table,
          where: 'account_id = ?$notIn',
          whereArgs: <Object?>[accountId, ...keep],
        );
      }

      // sync_meta keys look like 'tasks_local:<teamId>'.
      for (final prefix in const <String>[
        'tasks_local:',
        'team_members_local:',
      ]) {
        final rows = await txn.query(
          'sync_meta',
          columns: <String>['table_name'],
          where: 'account_id = ? AND table_name LIKE ?',
          whereArgs: <Object?>[accountId, '$prefix%'],
        );
        for (final row in rows) {
          final name = row['table_name']! as String;
          final teamId = name.substring(prefix.length);
          if (keep.contains(teamId)) continue;
          await txn.delete(
            'sync_meta',
            where: 'account_id = ? AND table_name = ?',
            whereArgs: <Object?>[accountId, name],
          );
        }
      }
    });
  }
}

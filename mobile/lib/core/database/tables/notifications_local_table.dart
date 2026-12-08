import 'package:tandem/core/data/dto/dto_parsers.dart';
import 'package:tandem/core/database/db_base_table.dart';
import 'package:tandem/core/domain/enums/notification_type.dart';
import 'package:tandem/core/domain/models/alert_view_model.dart';

class NotificationLocalRecord {
  const NotificationLocalRecord({
    required this.accountId,
    required this.id,
    required this.type,
    required this.createdAt,
    this.teamId,
    this.teamName,
    this.taskId,
    this.actorId,
    this.actorName,
    this.readAt,
  });

  factory NotificationLocalRecord.fromDomain(
    String accountId,
    AlertView view, {
    String? actorId,
  }) {
    return NotificationLocalRecord(
      accountId: accountId,
      id: view.id,
      type: view.type,
      teamId: view.teamId,
      teamName: view.teamName,
      taskId: view.taskId,
      actorId: actorId,
      actorName: view.actorName,
      readAt: view.readAt?.toUtc(),
      createdAt: view.createdAt.toUtc(),
    );
  }

  final String accountId;
  final String id;
  final NotificationType type;
  final String? teamId;
  final String? teamName;
  final String? taskId;
  final String? actorId;
  final String? actorName;
  final DateTime? readAt;
  final DateTime createdAt;

  AlertView toDomain() => AlertView(
    id: id,
    type: type,
    createdAt: createdAt,
    readAt: readAt,
    teamId: teamId,
    teamName: teamName,
    taskId: taskId,
    actorName: actorName,
  );
}

class NotificationsLocalTable extends DBBaseTable<NotificationLocalRecord> {
  NotificationsLocalTable([super.database]);

  static NotificationsLocalTable? _instance;

  static NotificationsLocalTable getInstance() =>
      _instance ??= NotificationsLocalTable();

  static void setInstance(NotificationsLocalTable instance) {
    _instance = instance;
  }

  @override
  String get tableName => 'notifications_local';

  @override
  NotificationLocalRecord fromMap(Map<String, Object?> map) =>
      NotificationLocalRecord(
        accountId: map['account_id']! as String,
        id: map['id']! as String,
        type: parseNotificationType(map['type']),
        teamId: map['team_id'] as String?,
        teamName: map['team_name'] as String?,
        taskId: map['task_id'] as String?,
        actorId: map['actor_id'] as String?,
        actorName: map['actor_name'] as String?,
        readAt: tryParseUtcDateTime(map['read_at']),
        createdAt: parseUtcDateTime(map['created_at']),
      );

  @override
  Map<String, Object?> toMap(NotificationLocalRecord item) =>
      <String, Object?>{
        'account_id': item.accountId,
        'id': item.id,
        'type': item.type.apiValue,
        'team_id': item.teamId,
        'team_name': item.teamName,
        'task_id': item.taskId,
        'actor_id': item.actorId,
        'actor_name': item.actorName,
        'read_at': item.readAt == null ? null : toUtcIso8601(item.readAt!),
        'created_at': toUtcIso8601(item.createdAt),
      };

  Future<List<AlertView>> listForAccount(String accountId) async {
    final rows = await getRecords(
      where: 'account_id = ?',
      whereArgs: <Object?>[accountId],
      orderBy: 'created_at DESC, id DESC',
    );
    return <AlertView>[for (final r in rows) r.toDomain()];
  }

  Future<void> markReadLocal({
    required String accountId,
    required String alertId,
    required DateTime readAt,
  }) async {
    final database = await db;
    await database.update(
      tableName,
      <String, Object?>{'read_at': toUtcIso8601(readAt)},
      where: 'account_id = ? AND id = ? AND read_at IS NULL',
      whereArgs: <Object?>[accountId, alertId],
    );
  }

  Future<void> markAllReadLocal({
    required String accountId,
    required DateTime readAt,
  }) async {
    final database = await db;
    await database.update(
      tableName,
      <String, Object?>{'read_at': toUtcIso8601(readAt)},
      where: 'account_id = ? AND read_at IS NULL',
      whereArgs: <Object?>[accountId],
    );
  }
}

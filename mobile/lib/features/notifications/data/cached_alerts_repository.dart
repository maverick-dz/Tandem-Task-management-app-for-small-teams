import 'package:tandem/core/database/tables/notifications_local_table.dart';
import 'package:tandem/core/database/tables/sync_meta_table.dart';
import 'package:tandem/core/database/tables/teams_local_table.dart';
import 'package:tandem/core/domain/models/alert_view_model.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/features/notifications/data/alerts_repository.dart';
import 'package:tandem/features/notifications/data/api_alerts_repository.dart';

/// Read-through cached [AlertsRepository] composing [AlertsApiRepo] and
/// `notifications_local`.
class AlertsCachedRepo implements AlertsRepository {
  AlertsCachedRepo({
    AlertsApiRepo? api,
    NotificationsLocalTable? notificationsTable,
    TeamsLocalTable? teamsTable,
    SyncMetaTable? syncMetaTable,
  }) : _api = api ?? AlertsApiRepo(),
       _notificationsTable =
           notificationsTable ?? NotificationsLocalTable.getInstance(),
       _teamsTable = teamsTable ?? TeamsLocalTable.getInstance(),
       _syncMetaTable = syncMetaTable ?? SyncMetaTable.getInstance();

  final AlertsApiRepo _api;
  final NotificationsLocalTable _notificationsTable;
  final TeamsLocalTable _teamsTable;
  final SyncMetaTable _syncMetaTable;

  @override
  Future<List<AlertView>> listAlerts({required String userId}) async {
    try {
      final alerts = await _api.listAlerts(userId: userId);
      await _notificationsTable.replaceAll(
        accountId: userId,
        items: <NotificationLocalRecord>[
          for (final a in alerts) NotificationLocalRecord.fromDomain(userId, a),
        ],
      );
      return alerts;
    } on ApiError catch (error) {
      if (!error.isNetwork) rethrow;
      final synced = await _syncMetaTable.lastSyncedAt(
        accountId: userId,
        syncKey: _notificationsTable.tableName,
      );
      if (synced == null) rethrow;
      return _notificationsTable.listForAccount(userId);
    }
  }

  @override
  Future<void> markRead({
    required String userId,
    required String alertId,
  }) async {
    await _api.markRead(userId: userId, alertId: alertId);
    await _notificationsTable.markReadLocal(
      accountId: userId,
      alertId: alertId,
      readAt: DateTime.now().toUtc(),
    );
  }

  @override
  Future<void> markAllRead({required String userId}) async {
    await _api.markAllRead(userId: userId);
    await _notificationsTable.markAllReadLocal(
      accountId: userId,
      readAt: DateTime.now().toUtc(),
    );
  }

  @override
  Future<Set<String>> listMyTeamIds({required String userId}) async {
    try {
      return await _api.listMyTeamIds(userId: userId);
    } on ApiError catch (error) {
      if (!error.isNetwork) rethrow;
      final synced = await _syncMetaTable.lastSyncedAt(
        accountId: userId,
        syncKey: _teamsTable.tableName,
      );
      if (synced == null) rethrow;
      final teams = await _teamsTable.listForAccount(userId);
      return <String>{for (final t in teams) t.id};
    }
  }
}

import 'package:tandem/core/data/dto/dto_parsers.dart';
import 'package:tandem/core/database/db_base_table.dart';

class SyncMetaRecord {
  const SyncMetaRecord({
    required this.accountId,
    required this.tableName,
    required this.lastSyncedAt,
  });

  final String accountId;
  final String tableName;
  final DateTime lastSyncedAt;
}

class SyncMetaTable extends DBBaseTable<SyncMetaRecord> {
  SyncMetaTable([super.database]);

  static SyncMetaTable? _instance;

  static SyncMetaTable getInstance() => _instance ??= SyncMetaTable();

  static void setInstance(SyncMetaTable instance) {
    _instance = instance;
  }

  @override
  String get tableName => 'sync_meta';

  @override
  String get primaryKeyColumn => 'table_name';

  @override
  SyncMetaRecord fromMap(Map<String, Object?> map) => SyncMetaRecord(
    accountId: map['account_id']! as String,
    tableName: map['table_name']! as String,
    lastSyncedAt: parseUtcDateTime(map['last_synced_at']),
  );

  @override
  Map<String, Object?> toMap(SyncMetaRecord item) => <String, Object?>{
    'account_id': item.accountId,
    'table_name': item.tableName,
    'last_synced_at': toUtcIso8601(item.lastSyncedAt),
  };

  Future<DateTime?> lastSyncedAt({
    required String accountId,
    required String syncKey,
  }) async {
    final row = await getById(syncKey, accountId: accountId);
    return row?.lastSyncedAt;
  }
}

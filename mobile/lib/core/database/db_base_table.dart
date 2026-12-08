import 'package:sqflite/sqflite.dart';
import 'package:tandem/core/database/local_database.dart';

/// Base table helper providing common CRUD and transactional `replaceAll`.
abstract class DBBaseTable<T> {
  DBBaseTable([LocalDatabase? database]) : _databaseOverride = database;

  final LocalDatabase? _databaseOverride;

  LocalDatabase get _db => _databaseOverride ?? LocalDatabase.getInstance();

  String get tableName;

  String get primaryKeyColumn => 'id';

  T fromMap(Map<String, Object?> map);

  Map<String, Object?> toMap(T item);

  Future<Database> get db => _db.database;

  Future<List<T>> getRecords({
    String? where,
    List<Object?>? whereArgs,
    String? orderBy,
  }) async {
    final database = await db;
    final rows = await database.query(
      tableName,
      where: where,
      whereArgs: whereArgs,
      orderBy: orderBy,
    );
    return <T>[for (final row in rows) fromMap(row)];
  }

  Future<T?> getById(String id, {String? accountId}) async {
    final database = await db;
    final where = accountId != null
        ? 'account_id = ? AND $primaryKeyColumn = ?'
        : '$primaryKeyColumn = ?';
    final whereArgs = accountId != null
        ? <Object?>[accountId, id]
        : <Object?>[id];
    final rows = await database.query(
      tableName,
      where: where,
      whereArgs: whereArgs,
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return fromMap(rows.first);
  }

  Future<void> insert(T item) async {
    final database = await db;
    await database.insert(
      tableName,
      toMap(item),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> update(
    T item, {
    required String where,
    required List<Object?> whereArgs,
  }) async {
    final database = await db;
    return database.update(
      tableName,
      toMap(item),
      where: where,
      whereArgs: whereArgs,
    );
  }

  Future<int> delete(String id, {String? accountId}) async {
    final database = await db;
    final where = accountId != null
        ? 'account_id = ? AND $primaryKeyColumn = ?'
        : '$primaryKeyColumn = ?';
    final whereArgs = accountId != null
        ? <Object?>[accountId, id]
        : <Object?>[id];
    return database.delete(tableName, where: where, whereArgs: whereArgs);
  }

  Future<int> deleteWhere({
    required String where,
    required List<Object?> whereArgs,
  }) async {
    final database = await db;
    return database.delete(tableName, where: where, whereArgs: whereArgs);
  }

  Future<int> count({String? where, List<Object?>? whereArgs}) async {
    final database = await db;
    final result = await database.rawQuery(
      'SELECT COUNT(*) AS cnt FROM $tableName'
      '${where != null ? ' WHERE $where' : ''}',
      whereArgs,
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// Replaces cached rows for [accountId] (optionally scoped by [extraWhere])
  /// and records the sync timestamp in `sync_meta` within one transaction.
  Future<void> replaceAll({
    required String accountId,
    required List<T> items,
    String? extraWhere,
    List<Object?>? extraWhereArgs,
    String? syncKey,
  }) async {
    final database = await db;
    final where = extraWhere != null
        ? 'account_id = ? AND ($extraWhere)'
        : 'account_id = ?';
    final whereArgs = <Object?>[accountId, ...?extraWhereArgs];
    final syncedAt = DateTime.now().toUtc().toIso8601String();

    await database.transaction((txn) async {
      await txn.delete(tableName, where: where, whereArgs: whereArgs);
      for (final item in items) {
        await txn.insert(
          tableName,
          toMap(item),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await txn.insert(
        'sync_meta',
        <String, Object?>{
          'account_id': accountId,
          'table_name': syncKey ?? tableName,
          'last_synced_at': syncedAt,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }
}

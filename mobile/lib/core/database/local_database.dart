import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Singleton SQLite database for offline read-through caching.
///
/// Never stores tokens, passwords, reset tokens, invite codes, or push tokens.
class LocalDatabase {
  LocalDatabase({
    this.databaseFactoryOverride,
    this.databasePath,
    this.version = currentVersion,
  });

  static const int currentVersion = 1;
  static const String defaultFileName = 'tandem_local.db';

  static LocalDatabase? _instance;

  /// Returns the shared [LocalDatabase] singleton.
  static LocalDatabase getInstance() => _instance ??= LocalDatabase();

  /// Replaces the singleton for tests.
  static void setInstance(LocalDatabase instance) {
    _instance = instance;
  }

  final DatabaseFactory? databaseFactoryOverride;
  final String? databasePath;
  final int version;

  Database? _db;

  /// All local table names that carry `account_id`.
  static const List<String> accountTables = <String>[
    'teams_local',
    'team_members_local',
    'tasks_local',
    'notifications_local',
    'profile_local',
    'sync_meta',
  ];

  /// Returns the open [Database], opening and migrating it on first access.
  Future<Database> get database async {
    final existing = _db;
    if (existing != null && existing.isOpen) return existing;

    final factory = databaseFactoryOverride ?? databaseFactory;
    final path =
        databasePath ??
        p.join(await factory.getDatabasesPath(), defaultFileName);

    final opened = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: version,
        onConfigure: _onConfigure,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
    _db = opened;
    return opened;
  }

  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _onCreate(Database db, int version) async {
    await _createV1Tables(db);
    if (version > 1) {
      await _onUpgrade(db, 1, version);
    }
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Migration steps per version; never drop user data silently.
    for (var next = oldVersion + 1; next <= newVersion; next++) {
      await _migrateStep(db, next);
    }
  }

  Future<void> _migrateStep(Database db, int targetVersion) async {
    switch (targetVersion) {
      case 1:
        await _createV1Tables(db);
      default:
        break;
    }
  }

  Future<void> _createV1Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS teams_local (
        account_id TEXT NOT NULL,
        id TEXT NOT NULL,
        name TEXT NOT NULL,
        purpose TEXT NOT NULL,
        my_role TEXT NOT NULL,
        member_count INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        PRIMARY KEY (account_id, id)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS team_members_local (
        account_id TEXT NOT NULL,
        team_id TEXT NOT NULL,
        user_id TEXT NOT NULL,
        full_name TEXT NOT NULL,
        role TEXT NOT NULL,
        joined_at TEXT NOT NULL,
        PRIMARY KEY (account_id, team_id, user_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS tasks_local (
        account_id TEXT NOT NULL,
        id TEXT NOT NULL,
        team_id TEXT NOT NULL,
        title TEXT NOT NULL,
        notes TEXT NOT NULL,
        assignee_id TEXT NOT NULL,
        assignee_name TEXT NOT NULL,
        created_by_id TEXT NOT NULL,
        created_by_name TEXT NOT NULL,
        status TEXT NOT NULL,
        deadline TEXT NOT NULL,
        reminder TEXT NOT NULL,
        completed_at TEXT,
        version INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        PRIMARY KEY (account_id, id)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS notifications_local (
        account_id TEXT NOT NULL,
        id TEXT NOT NULL,
        type TEXT NOT NULL,
        team_id TEXT,
        team_name TEXT,
        task_id TEXT,
        actor_id TEXT,
        actor_name TEXT,
        read_at TEXT,
        created_at TEXT NOT NULL,
        PRIMARY KEY (account_id, id)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS profile_local (
        account_id TEXT NOT NULL PRIMARY KEY,
        id TEXT NOT NULL,
        full_name TEXT NOT NULL,
        email TEXT NOT NULL,
        language TEXT NOT NULL,
        timezone TEXT NOT NULL,
        notify_assigned INTEGER NOT NULL,
        notify_reminders INTEGER NOT NULL,
        notify_overdue INTEGER NOT NULL,
        default_reminder TEXT NOT NULL,
        email_verified_at TEXT,
        created_at TEXT,
        updated_at TEXT,
        deleted_at TEXT,
        consent_policy_version TEXT,
        consent_accepted_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS sync_meta (
        account_id TEXT NOT NULL,
        table_name TEXT NOT NULL,
        last_synced_at TEXT NOT NULL,
        PRIMARY KEY (account_id, table_name)
      )
    ''');
  }

  /// Deletes every cached row belonging to [accountId] in one transaction.
  Future<void> clearAccountData(String accountId) async {
    final db = await database;
    await db.transaction((txn) async {
      for (final table in accountTables) {
        await txn.delete(
          table,
          where: 'account_id = ?',
          whereArgs: <Object?>[accountId],
        );
      }
    });
  }

  /// Deletes every cached row of every account in one transaction.
  Future<void> clearAllAccountData() async {
    final db = await database;
    await db.transaction((txn) async {
      for (final table in accountTables) {
        await txn.delete(table);
      }
    });
  }

  /// Deletes the cached rows of every account except [keepAccountId].
  Future<void> clearAccountDataExcept(String keepAccountId) async {
    final db = await database;
    await db.transaction((txn) async {
      for (final table in accountTables) {
        await txn.delete(
          table,
          where: 'account_id <> ?',
          whereArgs: <Object?>[keepAccountId],
        );
      }
    });
  }

  /// Closes the database connection if open.
  Future<void> close() async {
    final db = _db;
    _db = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }
}

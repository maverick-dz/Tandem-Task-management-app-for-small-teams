import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tandem/core/data/api_task_repository.dart';
import 'package:tandem/core/data/cached_task_repository.dart';
import 'package:tandem/core/database/local_database.dart';
import 'package:tandem/core/database/tables/notifications_local_table.dart';
import 'package:tandem/core/database/tables/profile_local_table.dart';
import 'package:tandem/core/database/tables/sync_meta_table.dart';
import 'package:tandem/core/database/tables/tasks_local_table.dart';
import 'package:tandem/core/database/tables/team_members_local_table.dart';
import 'package:tandem/core/database/tables/teams_local_table.dart';
import 'package:tandem/core/domain/enums/task_status.dart';
import 'package:tandem/core/domain/enums/team_purpose.dart';
import 'package:tandem/core/network/api_client.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/network/unauthorized_signal.dart';
import 'package:tandem/core/storage/token_storage.dart';
import 'package:tandem/features/auth/data/api_auth_repository.dart';
import 'package:tandem/features/auth/data/cached_auth_repository.dart';
import 'package:tandem/features/notifications/data/api_alerts_repository.dart';
import 'package:tandem/features/notifications/data/cached_alerts_repository.dart';
import 'package:tandem/features/teams/data/api_team_repository.dart';
import 'package:tandem/features/teams/data/cached_team_repository.dart';

class _ToggleAdapter implements HttpClientAdapter {
  _ToggleAdapter(this.handler);

  bool offline = false;
  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (offline) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      );
    }
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(int status, Object body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: <String, List<String>>{
    Headers.contentTypeHeader: <String>[Headers.jsonContentType],
  },
);

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  late LocalDatabase localDb;
  late TeamsLocalTable teamsTable;
  late TeamMembersLocalTable membersTable;
  late TasksLocalTable tasksTable;
  late NotificationsLocalTable alertsTable;
  late ProfileLocalTable profileTable;
  late SyncMetaTable syncMetaTable;

  setUp(() {
    localDb = LocalDatabase(
      databaseFactoryOverride: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );
    teamsTable = TeamsLocalTable(localDb);
    membersTable = TeamMembersLocalTable(localDb);
    tasksTable = TasksLocalTable(localDb);
    alertsTable = NotificationsLocalTable(localDb);
    profileTable = ProfileLocalTable(localDb);
    syncMetaTable = SyncMetaTable(localDb);
  });

  tearDown(() async {
    await localDb.close();
  });

  Dio makeDio(_ToggleAdapter adapter) {
    final dio = buildAppDio(
      tokenStorage: InMemoryTokenStorage('tok'),
      unauthorizedSignal: UnauthorizedSignal(),
      baseUrl: 'https://api.tandem.test/api/v1',
    );
    dio.httpClientAdapter = adapter;
    return dio;
  }

  test('TaskCachedRepo: online writes cache, offline reads it, empty offline throws, deleted rows disappear', () async {
    var serverTasks = <Map<String, dynamic>>[
      <String, dynamic>{
        'id': 'task1',
        'team_id': 't1',
        'title': 'First task',
        'notes': '',
        'assignee_id': 'u1',
        'assignee_name': 'Amina',
        'created_by_id': 'u1',
        'created_by_name': 'Amina',
        'status': 'todo',
        'deadline': '2026-07-01T12:00:00Z',
        'reminder_offset': 'one_day_before',
        'created_at': '2026-06-01T12:00:00Z',
        'completed_at': null,
        'is_overdue': false,
        'due_tomorrow': false,
        'version': 1,
      },
      <String, dynamic>{
        'id': 'task2',
        'team_id': 't1',
        'title': 'Second task',
        'notes': '',
        'assignee_id': 'u1',
        'assignee_name': 'Amina',
        'created_by_id': 'u1',
        'created_by_name': 'Amina',
        'status': 'todo',
        'deadline': '2026-07-02T12:00:00Z',
        'reminder_offset': 'one_day_before',
        'created_at': '2026-06-01T12:00:00Z',
        'completed_at': null,
        'is_overdue': false,
        'due_tomorrow': false,
        'version': 1,
      },
    ];

    final adapter = _ToggleAdapter((options) async {
      if (options.path == '/teams/t1/tasks') {
        return _json(200, serverTasks);
      }
      return _json(404, <String, dynamic>{'code': 'NOT_FOUND'});
    });

    final repo = TaskCachedRepo(
      api: TaskApiRepo(dio: makeDio(adapter)),
      tasksTable: tasksTable,
      membersTable: membersTable,
      syncMetaTable: syncMetaTable,
    );

    // Offline with empty cache throws ApiError.network.
    adapter.offline = true;
    await expectLater(
      repo.listTasks(userId: 'u1', teamId: 't1'),
      throwsA(isA<ApiError>().having((e) => e.isNetwork, 'isNetwork', isTrue)),
    );

    // Online populates cache.
    adapter.offline = false;
    final online = await repo.listTasks(userId: 'u1', teamId: 't1');
    expect(online, hasLength(2));

    // Offline now returns cached tasks.
    adapter.offline = true;
    final offline = await repo.listTasks(userId: 'u1', teamId: 't1');
    expect(offline, hasLength(2));

    // Offline write throws ApiError.network.
    await expectLater(
      repo.setStatus(userId: 'u1', taskId: 'task1', status: TaskStatus.done),
      throwsA(isA<ApiError>().having((e) => e.isNetwork, 'isNetwork', isTrue)),
    );

    // Server deletes task2; next online fetch removes it locally too.
    adapter.offline = false;
    serverTasks = <Map<String, dynamic>>[serverTasks.first];
    final afterDelete = await repo.listTasks(userId: 'u1', teamId: 't1');
    expect(afterDelete, hasLength(1));
    adapter.offline = true;
    final offlineAfterDelete = await repo.listTasks(userId: 'u1', teamId: 't1');
    expect(offlineAfterDelete, hasLength(1));
    expect(offlineAfterDelete.single.id, 'task1');
  });

  test(
    'TeamCachedRepo, AlertsCachedRepo, and AuthCachedRepo sign-out cleanup',
    () async {
      final adapter = _ToggleAdapter((options) async {
        if (options.path == '/auth/sign-in') {
          return _json(200, <String, dynamic>{
            'access_token': 'tok',
            'user': <String, dynamic>{
              'id': 'u1',
              'email': 'amina@tandem.example',
              'full_name': 'Amina',
              'language': 'en',
            },
          });
        }
        if (options.path == '/teams') {
          return _json(200, <dynamic>[
            <String, dynamic>{
              'id': 't1',
              'name': 'Core',
              'purpose': TeamPurpose.other.apiValue,
              'role': 'admin',
              'member_count': 1,
              'created_at': '2026-01-01T00:00:00Z',
            },
          ]);
        }
        if (options.path == '/notifications') {
          return _json(200, <dynamic>[
            <String, dynamic>{
              'id': 'n1',
              'type': 'task_assigned',
              'created_at': '2026-06-01T00:00:00Z',
              'read_at': null,
            },
          ]);
        }
        return _json(200, <String, dynamic>{});
      });

      final dio = makeDio(adapter);
      final authRepo = AuthCachedRepo(
        api: AuthApiRepo(dio: dio, tokenStorage: InMemoryTokenStorage()),
        profileTable: profileTable,
        database: localDb,
      );
      final teamRepo = TeamCachedRepo(
        api: TeamApiRepo(dio: dio),
        teamsTable: teamsTable,
        membersTable: membersTable,
        syncMetaTable: syncMetaTable,
      );
      final alertsRepo = AlertsCachedRepo(
        api: AlertsApiRepo(dio: dio),
        notificationsTable: alertsTable,
        teamsTable: teamsTable,
        syncMetaTable: syncMetaTable,
      );

      await authRepo.signIn(email: 'amina@tandem.example', password: 'secret');
      await teamRepo.listMyTeams(userId: 'u1');
      await alertsRepo.listAlerts(userId: 'u1');

      adapter.offline = true;
      expect(await teamRepo.listMyTeams(userId: 'u1'), hasLength(1));
      expect(await alertsRepo.listAlerts(userId: 'u1'), hasLength(1));

      // Sign out clears all local rows for u1.
      await authRepo.signOut();
      expect(await teamsTable.listForAccount('u1'), isEmpty);
      expect(await alertsTable.listForAccount('u1'), isEmpty);
      expect(await profileTable.getById('u1'), isNull);
    },
  );
}

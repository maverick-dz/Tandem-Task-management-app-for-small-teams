import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/data/api_task_repository.dart';
import 'package:tandem/core/domain/enums/reminder_offset.dart';
import 'package:tandem/core/domain/enums/task_status.dart';
import 'package:tandem/core/domain/enums/team_purpose.dart';
import 'package:tandem/core/network/api_client.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/network/unauthorized_signal.dart';
import 'package:tandem/core/permissions/role.dart';
import 'package:tandem/core/storage/token_storage.dart';
import 'package:tandem/features/auth/data/api_auth_repository.dart';
import 'package:tandem/features/auth/data/models/reset_status.dart';
import 'package:tandem/features/notifications/data/api_alerts_repository.dart';
import 'package:tandem/features/settings/data/api_feedback_repository.dart';
import 'package:tandem/features/settings/data/api_profile_repository.dart';
import 'package:tandem/features/settings/data/feedback_repository.dart';
import 'package:tandem/features/tasks/data/api_board_repository.dart';
import 'package:tandem/features/teams/data/api_team_repository.dart';

typedef _Handler = Future<ResponseBody> Function(RequestOptions options);

class _FakeHttpAdapter implements HttpClientAdapter {
  _FakeHttpAdapter(this.handler);

  final _Handler handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => handler(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(int statusCode, Object? body) {
  final text = body == null ? '' : jsonEncode(body);
  return ResponseBody.fromString(
    text,
    statusCode,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    },
  );
}

void main() {
  late InMemoryTokenStorage tokenStorage;
  late UnauthorizedSignal unauthorizedSignal;
  late List<RequestOptions> requests;

  Dio createDio(_Handler handler) {
    final dio = buildAppDio(
      tokenStorage: tokenStorage,
      unauthorizedSignal: unauthorizedSignal,
      baseUrl: 'https://api.tandem.test/api/v1',
    );
    dio.httpClientAdapter = _FakeHttpAdapter((options) async {
      requests.add(options);
      return handler(options);
    });
    return dio;
  }

  setUp(() {
    tokenStorage = InMemoryTokenStorage('tok_initial');
    unauthorizedSignal = UnauthorizedSignal();
    requests = <RequestOptions>[];
  });

  tearDown(() async {
    await unauthorizedSignal.dispose();
  });

  group('ApiClient & error mapping', () {
    test('attaches Bearer token and maps 401 to unauthorizedSignal', () async {
      var unauthorizedCount = 0;
      unauthorizedSignal.stream.listen((_) => unauthorizedCount++);

      final dio = createDio(
        (_) async => _jsonResponse(401, <String, dynamic>{
          'code': 'UNAUTHENTICATED',
          'message': 'expired',
        }),
      );
      final repo = TeamApiRepo(dio: dio);

      await expectLater(
        repo.listMyTeams(userId: 'u1'),
        throwsA(
          isA<ApiError>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.unauthenticated,
          ),
        ),
      );
      expect(requests.single.headers['Authorization'], 'Bearer tok_initial');
      await Future<void>.delayed(Duration.zero);
      expect(unauthorizedCount, 1);
    });

    test('maps 501 NOT_IMPLEMENTED to unavailable', () async {
      final dio = createDio(
        (_) async => _jsonResponse(501, <String, dynamic>{
          'code': 'NOT_IMPLEMENTED',
          'message': 'not implemented',
        }),
      );
      final repo = FeedbackApiRepo(dio: dio);

      await expectLater(
        repo.send(kind: FeedbackKind.idea, message: 'hi'),
        throwsA(
          isA<ApiError>()
              .having((e) => e.kind, 'kind', ApiErrorKind.unavailable)
              .having((e) => e.isUnavailable, 'isUnavailable', isTrue),
        ),
      );
    });

    test('maps network failure to ApiError.network', () async {
      final dio = createDio(
        (options) => throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        ),
      );
      final repo = AlertsApiRepo(dio: dio);

      await expectLater(
        repo.listAlerts(userId: 'u1'),
        throwsA(
          isA<ApiError>().having((e) => e.isNetwork, 'isNetwork', isTrue),
        ),
      );
    });
  });

  group('AuthApiRepo', () {
    test('signIn writes token, returns user, and 401 skips redirect', () async {
      var unauthorizedCount = 0;
      unauthorizedSignal.stream.listen((_) => unauthorizedCount++);

      final dio = createDio((options) async {
        if (options.data is Map &&
            (options.data as Map)['password'] == 'wrong') {
          return _jsonResponse(401, <String, dynamic>{
            'code': 'INVALID_CREDENTIALS',
            'message': 'bad',
          });
        }
        return _jsonResponse(200, <String, dynamic>{
          'access_token': 'new_tok',
          'user': <String, dynamic>{
            'id': 'u1',
            'email': 'amina@tandem.example',
            'full_name': 'Amina',
            'language': 'en',
          },
        });
      });
      final repo = AuthApiRepo(dio: dio, tokenStorage: tokenStorage);

      await expectLater(
        repo.signIn(email: 'amina@tandem.example', password: 'wrong'),
        throwsA(
          isA<ApiError>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.invalidCredentials,
          ),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(unauthorizedCount, 0);

      final user = await repo.signIn(
        email: 'amina@tandem.example',
        password: 'good',
      );
      expect(user.id, 'u1');
      expect(await tokenStorage.read(), 'new_tok');

      await repo.signOut();
      expect(await tokenStorage.read(), isNull);
    });

    test('password reset status & complete map RESET_LINK_INVALID', () async {
      final dio = createDio((options) async {
        if (options.path == '/auth/password-reset/status') {
          return _jsonResponse(200, <String, dynamic>{'status': 'pending'});
        }
        return _jsonResponse(400, <String, dynamic>{
          'code': 'RESET_LINK_INVALID',
          'message': 'invalid',
        });
      });
      final repo = AuthApiRepo(dio: dio, tokenStorage: tokenStorage);

      expect(await repo.resetStatus(token: 'tok_reset'), ResetStatus.pending);
      await expectLater(
        repo.completePasswordReset('newpass123', token: 'tok_reset'),
        throwsA(
          isA<ApiError>().having((e) => e.code, 'code', 'RESET_LINK_INVALID'),
        ),
      );
    });
  });

  group('TeamApiRepo', () {
    test('handles list, create, join errors, members, and invite', () async {
      final dio = createDio((options) async {
        if (options.path == '/teams' && options.method == 'GET') {
          return _jsonResponse(200, <dynamic>[
            <String, dynamic>{
              'id': 't1',
              'name': 'Core',
              'purpose': 'small_business',
              'role': 'admin',
              'member_count': 2,
              'created_at': '2026-01-01T00:00:00Z',
            },
          ]);
        }
        if (options.path == '/teams/join') {
          return _jsonResponse(404, <String, dynamic>{
            'code': 'INVALID_INVITE_CODE',
            'message': 'bad code',
          });
        }
        if (options.path == '/teams/t1/invite') {
          return _jsonResponse(200, <String, dynamic>{
            'team_id': 't1',
            'code': 'ABC234',
          });
        }
        return _jsonResponse(200, <String, dynamic>{
          'id': 't2',
          'name': 'New',
          'purpose': 'other',
          'created_at': '2026-01-02T00:00:00Z',
        });
      });
      final repo = TeamApiRepo(dio: dio);

      final teams = await repo.listMyTeams(userId: 'u1');
      expect(teams, hasLength(1));
      expect(teams.first.role, Role.admin);

      final created = await repo.createTeam(
        userId: 'u1',
        name: 'New',
        purpose: TeamPurpose.other,
      );
      expect(created.id, 't2');

      final invite = await repo.getInvite(userId: 'u1', teamId: 't1');
      expect(invite.code, 'ABC234');

      await expectLater(
        repo.joinTeam(userId: 'u1', inviteCode: 'BAD'),
        throwsA(
          isA<ApiError>().having((e) => e.code, 'code', 'INVALID_INVITE_CODE'),
        ),
      );
    });
  });

  group('TaskApiRepo & BoardApiRepo', () {
    test('createTask, setStatus, and loadBoard work over Dio', () async {
      final dio = createDio((options) async {
        if (options.path == '/teams/t1/tasks' && options.method == 'POST') {
          return _jsonResponse(201, <String, dynamic>{
            'id': 'task1',
            'team_id': 't1',
            'title': 'Ship API',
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
          });
        }
        if (options.path == '/tasks/task1/status') {
          return _jsonResponse(409, <String, dynamic>{
            'code': 'TASK_CONFLICT',
            'message': 'conflict',
          });
        }
        return _jsonResponse(200, <String, dynamic>{
          'todo': <dynamic>[],
          'in_progress': <dynamic>[],
          'done': <dynamic>[],
        });
      });

      final taskRepo = TaskApiRepo(dio: dio);
      final created = await taskRepo.createTask(
        userId: 'u1',
        teamId: 't1',
        title: 'Ship API',
        assigneeId: 'u1',
        deadline: DateTime.utc(2026, 7, 1, 12),
        reminderOffset: ReminderOffset.oneDayBefore,
      );
      expect(created.id, 'task1');

      await expectLater(
        taskRepo.setStatus(
          userId: 'u1',
          taskId: 'task1',
          status: TaskStatus.done,
          version: 1,
        ),
        throwsA(
          isA<ApiError>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.taskConflict,
          ),
        ),
      );

      final boardRepo = BoardApiRepo(dio: dio);
      final loaded = await boardRepo.loadBoard('t1');
      expect(loaded.board.progress.total, 0);
    });
  });

  group('AlertsApiRepo & ProfileApiRepo', () {
    test('listAlerts and profile policyVersion succeed', () async {
      final dio = createDio((options) async {
        if (options.path == '/notifications') {
          return _jsonResponse(200, <dynamic>[
            <String, dynamic>{
              'id': 'a1',
              'type': 'task_assigned',
              'created_at': '2026-06-01T10:00:00Z',
              'read_at': null,
              'team_id': 't1',
              'team_name': 'Core',
              'task_id': 'task1',
              'actor_name': 'Sara',
            },
          ]);
        }
        return _jsonResponse(200, <String, dynamic>{
          'policy_version': '2026-01',
        });
      });

      final alertsRepo = AlertsApiRepo(dio: dio);
      final alerts = await alertsRepo.listAlerts(userId: 'u1');
      expect(alerts, hasLength(1));
      expect(alerts.first.isRead, isFalse);

      final profileRepo = ProfileApiRepo(dio: dio);
      expect(await profileRepo.policyVersion(), '2026-01');
    });
  });
}

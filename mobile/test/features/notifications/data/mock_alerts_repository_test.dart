import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/domain/enums/notification_type.dart';
import 'package:tandem/core/mock/fixtures/demo_fixtures.dart';
import 'package:tandem/core/mock/fixtures/demo_teams.dart';
import 'package:tandem/core/mock/mock_clock.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/mock_ids.dart';
import 'package:tandem/core/mock/mock_providers.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/features/notifications/data/alerts_repository.dart';
import 'package:tandem/features/notifications/data/mock_alerts_repository.dart';
import 'package:tandem/features/teams/data/mock_team_repository.dart';

Matcher _apiError(ApiErrorKind kind) =>
    isA<ApiError>().having((e) => e.kind, 'kind', kind);

void main() {
  late ManualMockClock clock;
  late MockControls controls;
  late MockStore store;
  late DemoWorld world;
  late MockAlertsRepository repo;

  late String amina;
  late String sara;
  late String lina;
  late String omar;

  setUp(() {
    clock = ManualMockClock(DateTime.utc(2026, 11, 28, 12));
    controls = MockControls.instant();
    store = MockStore(clock: clock, ids: MockIdGenerator());
    world = seedDemoFixtures(store);
    repo = MockAlertsRepository(store: store, controls: controls);
    amina = world.users.amina.id;
    sara = world.users.sara.id;
    lina = world.users.lina.id;
    omar = world.users.omar.id;
  });

  group('listAlerts', () {
    test('gives the eight alerts of Amina, newest first', () async {
      final alerts = await repo.listAlerts(userId: amina);
      expect(alerts, hasLength(8));
      expect(alerts.map((a) => a.type).toList(), <NotificationType>[
        NotificationType.taskAssigned,
        NotificationType.taskReminder,
        NotificationType.taskOverdue,
        NotificationType.taskCompleted,
        NotificationType.memberJoined,
        NotificationType.weeklySummary,
        NotificationType.taskAssigned,
        NotificationType.taskCompleted,
      ]);
      for (var i = 1; i < alerts.length; i++) {
        expect(alerts[i - 1].createdAt.isAfter(alerts[i].createdAt), isTrue);
      }
    });

    test('covers all six types', () async {
      final alerts = await repo.listAlerts(userId: amina);
      expect(
        alerts.map((a) => a.type).toSet(),
        NotificationType.values.toSet(),
      );
    });

    test('mixes read and unread', () async {
      final alerts = await repo.listAlerts(userId: amina);
      expect(alerts.map((a) => a.isRead).toList(), <bool>[
        false,
        false,
        false,
        true,
        false,
        true,
        true,
        true,
      ]);
    });

    test('joins the team name and the actor name', () async {
      final first = (await repo.listAlerts(userId: amina)).first;
      expect(first.teamId, world.teams.cafeAtlas.id);
      expect(first.teamName, 'Café Atlas');
      expect(first.actorName, 'Sara');
      expect(first.taskId, isNotNull);
    });

    test('an alert without an actor has no actor name', () async {
      final reminder = (await repo.listAlerts(userId: amina))[1];
      expect(reminder.type, NotificationType.taskReminder);
      expect(reminder.actorName, isNull);
      expect(reminder.teamName, 'Final-year project');
    });

    test('an alert without a task has no task id', () async {
      final alerts = await repo.listAlerts(userId: amina);
      final joined = alerts.firstWhere(
        (a) => a.type == NotificationType.memberJoined,
      );
      expect(joined.taskId, isNull);
      expect(joined.actorName, 'نذير بوزيد');
      final weekly = alerts.firstWhere(
        (a) => a.type == NotificationType.weeklySummary,
      );
      expect(weekly.taskId, isNull);
      expect(weekly.actorName, isNull);
    });

    test('one alert is older than a week', () async {
      final alerts = await repo.listAlerts(userId: amina);
      final week = clock.now().subtract(const Duration(days: 7));
      expect(alerts.where((a) => a.createdAt.isBefore(week)), hasLength(1));
    });

    test('a person sees only their own alerts', () async {
      final mine = await repo.listAlerts(userId: amina);
      final hers = await repo.listAlerts(userId: sara);
      expect(hers, isNotEmpty);
      final mineIds = mine.map((a) => a.id).toSet();
      expect(hers.any((a) => mineIds.contains(a.id)), isFalse);
    });

    test('a person with no alerts gets an empty list', () async {
      expect(await repo.listAlerts(userId: omar), isEmpty);
    });

    test('alerts with the same time are ordered by id, descending', () async {
      final at = clock.now();
      final a = store.addNotification(
        userId: omar,
        type: NotificationType.weeklySummary,
        createdAt: at,
      );
      final b = store.addNotification(
        userId: omar,
        type: NotificationType.weeklySummary,
        createdAt: at,
      );
      final ids = (await repo.listAlerts(userId: omar))
          .map((x) => x.id)
          .toList();
      final expected = <String>[a.id, b.id]..sort((x, y) => y.compareTo(x));
      expect(ids, expected);
    });

    test(
      'a deleted or archived team keeps the alert but loses its name',
      () async {
        store.deleteTeam(world.teams.cafeAtlas.id);
        store.archiveTeam(world.teams.finalYearProject.id);
        final alerts = await repo.listAlerts(userId: amina);
        expect(alerts, hasLength(8));
        final first = alerts.first;
        expect(first.teamId, world.teams.cafeAtlas.id);
        expect(first.teamName, isNull);
        expect(alerts[1].teamName, isNull);
      },
    );

    test('a soft-deleted actor shows as no name', () async {
      store.deleteUser(sara);
      final first = (await repo.listAlerts(userId: amina)).first;
      expect(first.actorName, isNull);
    });

    test('an unknown or soft-deleted person is unauthenticated', () async {
      await expectLater(
        repo.listAlerts(userId: 'nobody'),
        throwsA(_apiError(ApiErrorKind.unauthenticated)),
      );
      store.deleteUser(amina);
      await expectLater(
        repo.listAlerts(userId: amina),
        throwsA(_apiError(ApiErrorKind.unauthenticated)),
      );
    });

    test('a network failure is an error, then it works again', () async {
      controls.failNext();
      await expectLater(
        repo.listAlerts(userId: amina),
        throwsA(_apiError(ApiErrorKind.network)),
      );
      expect(await repo.listAlerts(userId: amina), hasLength(8));
    });
  });

  group('markRead', () {
    test('marks one alert read and nothing else', () async {
      final before = await repo.listAlerts(userId: amina);
      final target = before.first;
      clock.advance(const Duration(minutes: 3));
      await repo.markRead(userId: amina, alertId: target.id);
      final after = await repo.listAlerts(userId: amina);
      expect(after.first.isRead, isTrue);
      expect(after.first.readAt, clock.now());
      expect(
        after.skip(1).map((a) => a.isRead).toList(),
        before.skip(1).map((a) => a.isRead).toList(),
      );
    });

    test('reading again keeps the first read time', () async {
      final target = (await repo.listAlerts(userId: amina)).first;
      await repo.markRead(userId: amina, alertId: target.id);
      final firstTime = (await repo.listAlerts(userId: amina)).first.readAt;
      clock.advance(const Duration(hours: 1));
      await repo.markRead(userId: amina, alertId: target.id);
      expect((await repo.listAlerts(userId: amina)).first.readAt, firstTime);
    });

    test('an alert that is already read stays as it was', () async {
      final read = (await repo.listAlerts(userId: amina))
          .firstWhere((a) => a.isRead);
      clock.advance(const Duration(hours: 1));
      await repo.markRead(userId: amina, alertId: read.id);
      final again = (await repo.listAlerts(userId: amina))
          .firstWhere((a) => a.id == read.id);
      expect(again.readAt, read.readAt);
    });

    test("somebody else's alert and an unknown id are notFound", () async {
      final hers = (await repo.listAlerts(userId: sara)).first;
      await expectLater(
        repo.markRead(userId: amina, alertId: hers.id),
        throwsA(_apiError(ApiErrorKind.notFound)),
      );
      await expectLater(
        repo.markRead(userId: amina, alertId: 'no-such-alert'),
        throwsA(_apiError(ApiErrorKind.notFound)),
      );
      expect((await repo.listAlerts(userId: sara)).first.isRead, isFalse);
    });

    test('a failed call leaves the alert unread', () async {
      final target = (await repo.listAlerts(userId: amina)).first;
      controls.failNext();
      await expectLater(
        repo.markRead(userId: amina, alertId: target.id),
        throwsA(_apiError(ApiErrorKind.network)),
      );
      expect((await repo.listAlerts(userId: amina)).first.isRead, isFalse);
    });

    test('an unknown person is unauthenticated', () async {
      await expectLater(
        repo.markRead(userId: 'nobody', alertId: 'x'),
        throwsA(_apiError(ApiErrorKind.unauthenticated)),
      );
    });
  });

  group('markAllRead', () {
    test('marks every alert of the person read', () async {
      await repo.markAllRead(userId: amina);
      final alerts = await repo.listAlerts(userId: amina);
      expect(alerts, hasLength(8));
      expect(alerts.every((a) => a.isRead), isTrue);
    });

    test('keeps the read time of alerts that were already read', () async {
      final before = await repo.listAlerts(userId: amina);
      clock.advance(const Duration(hours: 2));
      await repo.markAllRead(userId: amina);
      final after = await repo.listAlerts(userId: amina);
      for (var i = 0; i < before.length; i++) {
        if (before[i].isRead) {
          expect(after[i].readAt, before[i].readAt);
        } else {
          expect(after[i].readAt, clock.now());
        }
      }
    });

    test("does not touch other people's alerts", () async {
      await repo.markAllRead(userId: amina);
      final hers = await repo.listAlerts(userId: sara);
      expect(hers.any((a) => !a.isRead), isTrue);
    });

    test('is fine with no alerts and when run twice', () async {
      await repo.markAllRead(userId: omar);
      await repo.markAllRead(userId: amina);
      await repo.markAllRead(userId: amina);
      expect(await repo.listAlerts(userId: omar), isEmpty);
    });

    test('a failed call changes nothing', () async {
      controls.failNext();
      await expectLater(
        repo.markAllRead(userId: amina),
        throwsA(_apiError(ApiErrorKind.network)),
      );
      final alerts = await repo.listAlerts(userId: amina);
      expect(alerts.where((a) => !a.isRead), hasLength(4));
    });
  });

  group('with the teams repository', () {
    test('a join shows up as an unread alert for the Admin', () async {
      final teams = MockTeamRepository(store: store, controls: controls);
      await teams.joinTeam(
        userId: amina,
        inviteCode: demoVolunteersOranInviteCode,
      );
      final alerts = await repo.listAlerts(userId: lina);
      final joined = alerts.firstWhere(
        (a) =>
            a.type == NotificationType.memberJoined &&
            a.teamId == world.teams.volunteersOran.id,
      );
      expect(joined.isRead, isFalse);
      expect(joined.actorName, 'Amina');
      expect(joined.teamName, 'Volunteers Oran');
      expect(joined.taskId, isNull);
      expect(alerts.first.id, joined.id);
    });
  });

  group('provider', () {
    test('the default repository is the mock on the demo store', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final repository = container.read(alertsRepositoryProvider);
      expect(repository, isA<MockAlertsRepository>());
      container.read(mockControlsProvider)
        ..latency = Duration.zero
        ..failNetwork = false;
      final demoStore = container.read(mockStoreProvider);
      final aminaId = demoStore.findUserByEmail('amina@tandem.example')!.id;
      expect(await repository.listAlerts(userId: aminaId), hasLength(8));
    });
  });
}

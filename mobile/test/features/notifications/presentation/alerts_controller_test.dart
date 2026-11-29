import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/enums/notification_type.dart';
import 'package:tandem/core/domain/models/alert_view_model.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/features/notifications/data/alerts_repository.dart';
import 'package:tandem/features/notifications/presentation/state/alerts_controller.dart';

import 'alerts_test_harness.dart';

Matcher _apiError(ApiErrorKind kind) =>
    isA<ApiError>().having((e) => e.kind, 'kind', kind);

AlertView _alert(String id, {bool read = false}) => AlertView(
  id: id,
  type: NotificationType.weeklySummary,
  createdAt: DateTime.utc(2026, 11, 28, 10),
  readAt: read ? DateTime.utc(2026, 11, 28, 11) : null,
);

/// A repository whose `listAlerts` can be held back, so a test decides which
/// answer arrives first.
class _GatedRepository implements AlertsRepository {
  final Map<String, List<AlertView>> data = <String, List<AlertView>>{};
  bool manual = false;
  final List<({String userId, Completer<List<AlertView>> done})> calls =
      <({String userId, Completer<List<AlertView>> done})>[];

  @override
  Future<List<AlertView>> listAlerts({required String userId}) {
    if (!manual) return Future<List<AlertView>>.value(data[userId] ?? []);
    final done = Completer<List<AlertView>>();
    calls.add((userId: userId, done: done));
    return done.future;
  }

  @override
  Future<Set<String>> listMyTeamIds({required String userId}) async =>
      <String>{};

  @override
  Future<void> markRead({
    required String userId,
    required String alertId,
  }) async {}

  @override
  Future<void> markAllRead({required String userId}) async {}
}

void main() {
  group('loading', () {
    test('loads the alerts of the signed-in person, newest first', () async {
      final h = makeAlertsContainer(signInAs: (u) => u.amina);
      final data = await h.container.read(alertsControllerProvider.future);

      expect(data.alerts, hasLength(8));
      for (var i = 1; i < data.alerts.length; i++) {
        expect(
          data.alerts[i - 1].createdAt.isAfter(data.alerts[i].createdAt),
          isTrue,
        );
      }
      expect(data.hasUnread, isTrue);
      expect(data.alerts.where((a) => !a.isRead), hasLength(4));
    });

    test('knows the ids of the teams of the person', () async {
      final h = makeAlertsContainer(signInAs: (u) => u.amina);
      final data = await h.container.read(alertsControllerProvider.future);
      final mine = h.store
          .teamsOf(h.world.users.amina.id)
          .map((e) => e.team.id)
          .toSet();
      expect(data.teamIds, mine);
      expect(data.showTeamChip, isTrue);
    });

    test('one team means no team chip', () async {
      // Nobody in the demo world is in exactly one team (Omar is in none), so
      // put Omar in one.
      final h = makeAlertsContainer(signInAs: (u) => u.omar);
      h.store.addMember(h.world.teams.cafeAtlas.id, h.world.users.omar.id);
      final data = await h.container.read(alertsControllerProvider.future);
      expect(data.teamIds, <String>{h.world.teams.cafeAtlas.id});
      expect(data.showTeamChip, isFalse);
    });

    test('a person with no alerts gets an empty list', () async {
      final h = makeAlertsContainer(signInAs: (u) => u.omar);
      final data = await h.container.read(alertsControllerProvider.future);
      expect(data.alerts, isEmpty);
      expect(data.hasUnread, isFalse);
    });

    test(
      'signed out gives an empty state and does not call the store',
      () async {
        final h = makeAlertsContainer();
        final data = await h.container.read(alertsControllerProvider.future);
        expect(data.alerts, isEmpty);
        expect(data.teamIds, isEmpty);
      },
    );
  });

  group('markRead', () {
    test('marks one alert read and loads again', () async {
      final h = makeAlertsContainer(signInAs: (u) => u.amina);
      final before = await h.container.read(alertsControllerProvider.future);
      final target = before.alerts.firstWhere((a) => !a.isRead);

      await h.container
          .read(alertsControllerProvider.notifier)
          .markRead(target.id);

      final after = h.container.read(alertsControllerProvider).requireValue;
      expect(after.alerts.firstWhere((a) => a.id == target.id).isRead, isTrue);
      expect(after.alerts.where((a) => !a.isRead), hasLength(3));
      expect(after.alerts, hasLength(8));
    });

    test('reading an alert twice changes nothing', () async {
      final h = makeAlertsContainer(signInAs: (u) => u.amina);
      final before = await h.container.read(alertsControllerProvider.future);
      final id = before.alerts.first.id;
      final controller = h.container.read(alertsControllerProvider.notifier);

      await controller.markRead(id);
      final first = h.container.read(alertsControllerProvider).requireValue;
      await controller.markRead(id);
      final second = h.container.read(alertsControllerProvider).requireValue;

      expect(second.alerts, first.alerts);
    });

    test(
      'an unknown alert is notFound, and the list is loaded again',
      () async {
        final h = makeAlertsContainer(signInAs: (u) => u.amina);
        await h.container.read(alertsControllerProvider.future);

        await expectLater(
          h.container
              .read(alertsControllerProvider.notifier)
              .markRead('no-such-alert'),
          throwsA(_apiError(ApiErrorKind.notFound)),
        );
        expect(
          h.container.read(alertsControllerProvider).requireValue.alerts,
          hasLength(8),
        );
      },
    );

    test('an alert of another person is notFound', () async {
      final h = makeAlertsContainer(signInAs: (u) => u.amina);
      await h.container.read(alertsControllerProvider.future);
      final saras = h.store.notificationsOf(h.world.users.sara.id).first;

      await expectLater(
        h.container.read(alertsControllerProvider.notifier).markRead(saras.id),
        throwsA(_apiError(ApiErrorKind.notFound)),
      );
      expect(saras.readAt, isNull);
    });

    test('a network failure throws and leaves the list as it was', () async {
      final h = makeAlertsContainer(signInAs: (u) => u.amina);
      final before = await h.container.read(alertsControllerProvider.future);
      final target = before.alerts.firstWhere((a) => !a.isRead);

      h.controls.failNext();
      await expectLater(
        h.container.read(alertsControllerProvider.notifier).markRead(target.id),
        throwsA(_apiError(ApiErrorKind.network)),
      );

      final after = h.container.read(alertsControllerProvider).requireValue;
      expect(after.alerts, before.alerts);

      // And it works when tried again.
      await h.container
          .read(alertsControllerProvider.notifier)
          .markRead(target.id);
      expect(
        h.container
            .read(alertsControllerProvider)
            .requireValue
            .alerts
            .firstWhere((a) => a.id == target.id)
            .isRead,
        isTrue,
      );
    });
  });

  group('markAllRead', () {
    test('reads every alert and keeps them in the list', () async {
      final h = makeAlertsContainer(signInAs: (u) => u.amina);
      await h.container.read(alertsControllerProvider.future);

      await h.container.read(alertsControllerProvider.notifier).markAllRead();

      final after = h.container.read(alertsControllerProvider).requireValue;
      expect(after.alerts, hasLength(8));
      expect(after.hasUnread, isFalse);
    });

    test('does not touch the alerts of somebody else', () async {
      final h = makeAlertsContainer(signInAs: (u) => u.amina);
      await h.container.read(alertsControllerProvider.future);

      await h.container.read(alertsControllerProvider.notifier).markAllRead();

      final saras = h.store.notificationsOf(h.world.users.sara.id);
      expect(saras.any((n) => n.readAt == null), isTrue);
    });

    test('a network failure throws and changes nothing', () async {
      final h = makeAlertsContainer(signInAs: (u) => u.amina);
      final before = await h.container.read(alertsControllerProvider.future);

      h.controls.failNext();
      await expectLater(
        h.container.read(alertsControllerProvider.notifier).markAllRead(),
        throwsA(_apiError(ApiErrorKind.network)),
      );
      expect(
        h.container.read(alertsControllerProvider).requireValue.alerts,
        before.alerts,
      );
    });
  });

  group('errors', () {
    test('a failed first load is an error state', () async {
      final h = makeAlertsContainer(signInAs: (u) => u.amina);
      h.controls.failNext();

      await expectLater(
        h.container.read(alertsControllerProvider.future),
        throwsA(_apiError(ApiErrorKind.network)),
      );
      expect(h.container.read(alertsControllerProvider).hasError, isTrue);
    });

    test(
      'invalidating after a failure loads again (no automatic retry)',
      () async {
        final h = makeAlertsContainer(signInAs: (u) => u.amina);
        h.controls.failNext();
        await expectLater(
          h.container.read(alertsControllerProvider.future),
          throwsA(isA<ApiError>()),
        );

        h.container.invalidate(alertsControllerProvider);
        final data = await h.container.read(alertsControllerProvider.future);
        expect(data.alerts, hasLength(8));
      },
    );

    test('a failed reload throws and keeps the current list', () async {
      final h = makeAlertsContainer(signInAs: (u) => u.amina);
      final before = await h.container.read(alertsControllerProvider.future);

      h.controls.failNext();
      await expectLater(
        h.container.read(alertsControllerProvider.notifier).reload(),
        throwsA(_apiError(ApiErrorKind.network)),
      );
      expect(
        h.container.read(alertsControllerProvider).requireValue.alerts,
        before.alerts,
      );
    });
  });

  group('reload', () {
    test('picks up an alert that arrived since', () async {
      final h = makeAlertsContainer(signInAs: (u) => u.amina);
      await h.container.read(alertsControllerProvider.future);
      h.store.addNotification(
        userId: h.world.users.amina.id,
        type: NotificationType.taskReminder,
      );

      await h.container.read(alertsControllerProvider.notifier).reload();

      expect(
        h.container.read(alertsControllerProvider).requireValue.alerts,
        hasLength(9),
      );
    });
  });

  group('stale results', () {
    test('an answer for the account that signed out is dropped', () async {
      final repo = _GatedRepository();
      final h = makeAlertsContainer(
        signInAs: (u) => u.amina,
        overrides: <Override>[alertsRepositoryProvider.overrideWithValue(repo)],
      );
      final amina = h.world.users.amina.id;
      final sara = h.world.users.sara.id;
      repo.data[amina] = <AlertView>[_alert('amina-1')];
      repo.data[sara] = <AlertView>[_alert('sara-1')];
      await h.container.read(alertsControllerProvider.future);

      repo.manual = true;
      final pending = h.container
          .read(alertsControllerProvider.notifier)
          .reload();
      await Future<void>.delayed(Duration.zero);
      expect(repo.calls, hasLength(1));

      // The account changes while the answer is on its way.
      h.container
          .read(authStateProvider.notifier)
          .signIn(alertsUserOf(h.world.users.sara));
      final next = h.container.read(alertsControllerProvider.future);
      await Future<void>.delayed(Duration.zero);
      expect(repo.calls, hasLength(2));

      repo.calls[0].done.complete(<AlertView>[_alert('amina-late')]);
      await pending;
      repo.calls[1].done.complete(<AlertView>[_alert('sara-1')]);
      final data = await next;

      expect(data.alerts.map((a) => a.id), <String>['sara-1']);
      expect(
        h.container
            .read(alertsControllerProvider)
            .requireValue
            .alerts
            .map((a) => a.id),
        <String>['sara-1'],
      );
    });

    test('an answer that arrives after sign-out is dropped', () async {
      final repo = _GatedRepository();
      final h = makeAlertsContainer(
        signInAs: (u) => u.amina,
        overrides: <Override>[alertsRepositoryProvider.overrideWithValue(repo)],
      );
      repo.data[h.world.users.amina.id] = <AlertView>[_alert('amina-1')];
      await h.container.read(alertsControllerProvider.future);

      repo.manual = true;
      final pending = h.container
          .read(alertsControllerProvider.notifier)
          .reload();
      await Future<void>.delayed(Duration.zero);

      h.container.read(authStateProvider.notifier).signOut();
      final signedOut = await h.container.read(alertsControllerProvider.future);
      repo.calls[0].done.complete(<AlertView>[_alert('amina-late')]);
      await pending;

      expect(signedOut.alerts, isEmpty);
      expect(
        h.container.read(alertsControllerProvider).requireValue.alerts,
        isEmpty,
      );
    });

    test('an older reload never overwrites a newer one', () async {
      final repo = _GatedRepository();
      final h = makeAlertsContainer(
        signInAs: (u) => u.amina,
        overrides: <Override>[alertsRepositoryProvider.overrideWithValue(repo)],
      );
      repo.data[h.world.users.amina.id] = <AlertView>[_alert('first')];
      await h.container.read(alertsControllerProvider.future);

      repo.manual = true;
      final controller = h.container.read(alertsControllerProvider.notifier);
      final older = controller.reload();
      final newer = controller.reload();
      await Future<void>.delayed(Duration.zero);
      expect(repo.calls, hasLength(2));

      repo.calls[1].done.complete(<AlertView>[_alert('newer')]);
      await newer;
      repo.calls[0].done.complete(<AlertView>[_alert('older')]);
      await older;

      expect(
        h.container
            .read(alertsControllerProvider)
            .requireValue
            .alerts
            .map((a) => a.id),
        <String>['newer'],
      );
    });
  });

  group('account switch', () {
    test('one account never sees the alerts of another', () async {
      final h = makeAlertsContainer(signInAs: (u) => u.amina);
      final amina = await h.container.read(alertsControllerProvider.future);
      expect(amina.alerts, hasLength(8));

      switchAccount(h.container, h.world.users.sara);
      final sara = await h.container.read(alertsControllerProvider.future);

      final aminaIds = amina.alerts.map((a) => a.id).toSet();
      expect(sara.alerts, isNotEmpty);
      expect(sara.alerts.any((a) => aminaIds.contains(a.id)), isFalse);
    });

    test('signing out empties the list', () async {
      final h = makeAlertsContainer(signInAs: (u) => u.amina);
      await h.container.read(alertsControllerProvider.future);

      h.container.read(authStateProvider.notifier).signOut();
      final data = await h.container.read(alertsControllerProvider.future);

      expect(data.alerts, isEmpty);
      expect(data.teamIds, isEmpty);
    });

    test('a person with no alerts after one with alerts sees none', () async {
      final h = makeAlertsContainer(signInAs: (u) => u.amina);
      await h.container.read(alertsControllerProvider.future);

      switchAccount(h.container, h.world.users.omar);
      final data = await h.container.read(alertsControllerProvider.future);

      expect(data.alerts, isEmpty);
    });
  });
}

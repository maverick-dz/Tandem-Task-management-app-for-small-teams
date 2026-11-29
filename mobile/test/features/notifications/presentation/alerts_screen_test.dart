import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/domain/enums/notification_type.dart';
import 'package:tandem/core/mock/fixtures/demo_fixtures.dart';
import 'package:tandem/core/mock/fixtures/demo_users.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/core/mock/records/user_record.dart';
import 'package:tandem/core/widgets/loading_skeleton.dart';
import 'package:tandem/l10n/app_localizations_ar.dart';

import 'alerts_test_harness.dart';

const _networkMessage = 'No connection. Check your network and try again.';

/// How far to pull down. A RefreshIndicator only starts after the drag has
/// covered about a quarter of the viewport, and the viewport is 1800 tall.
const double _pullDistance = 1400;

/// Tall enough that every row of Amina's eight alerts is built.
const Size _tall = Size(390, 1800);

Future<AlertsHarness> _pump(
  WidgetTester tester, {
  UserRecord Function(DemoUsers users)? who,
  Locale? locale,
  Size size = _tall,
  double textScale = 1,
  MockControls? controls,
  bool settle = true,
  void Function(MockStore store, DemoWorld world)? prepare,
}) => pumpAlerts(
  tester,
  signInAs: who ?? (u) => u.amina,
  locale: locale,
  size: size,
  textScale: textScale,
  controls: controls,
  settle: settle,
  prepare: prepare,
);

Finder _row(String id) => find.byKey(ValueKey<String>('alert-row-$id'));

Finder _withPrefix(String prefix) => find.byWidgetPredicate((w) {
  final key = w.key;
  return key is ValueKey<String> && key.value.startsWith(prefix);
});

Finder get _rows => _withPrefix('alert-row-');
Finder get _unreadMarks => _withPrefix('alert-unread-');

/// Amina's alerts, newest first: assigned (2 h), reminder (5 h), overdue
/// (1 d), completed (2 d, read), member joined (3 d), weekly summary (5 d,
/// read), assigned (6 d, read), completed (10 d, read).
List<String> _aminaIds(AlertsHarness h) =>
    h.store.notificationsOf(h.world.users.amina.id).map((n) => n.id).toList();

/// Pumps for [ms] milliseconds in small steps. `pumpAndSettle` would wait out
/// the snack bar and its message would be gone before the test looks.
Future<void> _pumpFor(WidgetTester tester, [int ms = 1500]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

bool _markAllEnabled(WidgetTester tester) =>
    tester
        .widget<InkWell>(find.byKey(const ValueKey<String>('alerts-mark-all')))
        .onTap !=
    null;

void main() {
  group('data', () {
    testWidgets('shows every alert in two groups, newest first', (
      tester,
    ) async {
      final h = await _pump(tester);

      expect(find.text('Alerts'), findsOneWidget);
      expect(_rows, findsNWidgets(8));
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Earlier'), findsOneWidget);

      final ids = _aminaIds(h);
      final tops = <double>[
        for (final id in ids) tester.getTopLeft(_row(id)).dy,
      ];
      final sorted = List<double>.of(tops)..sort();
      expect(tops, sorted);

      // Two alerts are from today, six are earlier.
      final todayHeading = tester.getTopLeft(find.text('Today')).dy;
      final earlierHeading = tester.getTopLeft(find.text('Earlier')).dy;
      expect(tops[1], lessThan(earlierHeading));
      expect(tops[2], greaterThan(earlierHeading));
      expect(todayHeading, lessThan(tops[0]));
    });

    testWidgets('writes one sentence per alert, with relative times', (
      tester,
    ) async {
      await _pump(tester);

      expect(
        find.text('Sara assigned you a task in Café Atlas.'),
        findsOneWidget,
      );
      expect(
        find.text('A task in Final-year project is due soon.'),
        findsOneWidget,
      );
      expect(
        find.text('A task in Final-year project is overdue.'),
        findsOneWidget,
      );
      expect(
        find.text('Yacine completed a task in Final-year project.'),
        findsOneWidget,
      );
      expect(find.text('نذير بوزيد joined Study group.'), findsOneWidget);
      expect(
        find.text('Your weekly summary for Final-year project is ready.'),
        findsOneWidget,
      );
      expect(find.text('2 hours ago'), findsOneWidget);
      expect(find.text('5 hours ago'), findsOneWidget);
      expect(find.text('1 day ago'), findsOneWidget);
      expect(find.text('10 days ago'), findsOneWidget);
    });

    testWidgets('unread alerts have a dot with the word New', (tester) async {
      await _pump(tester);

      expect(_unreadMarks, findsNWidgets(4));
      expect(find.text('New'), findsNWidgets(4));
    });

    testWidgets('a team chip appears when the person is in two teams or more', (
      tester,
    ) async {
      final h = await _pump(tester);
      for (final id in _aminaIds(h)) {
        expect(find.byKey(ValueKey<String>('alert-team-$id')), findsOneWidget);
      }
    });

    testWidgets('no team chip for a person with one team', (tester) async {
      // Nobody in the demo world is in exactly one team, so put Omar in one
      // and give him an alert.
      final h = await _pump(
        tester,
        who: (u) => u.omar,
        prepare: (store, world) {
          store.addMember(world.teams.cafeAtlas.id, world.users.omar.id);
          store.addNotification(
            userId: world.users.omar.id,
            type: NotificationType.weeklySummary,
            teamId: world.teams.cafeAtlas.id,
          );
        },
      );
      final id = h.store.notificationsOf(h.world.users.omar.id).first.id;

      expect(_row(id), findsOneWidget);
      expect(find.byKey(ValueKey<String>('alert-team-$id')), findsNothing);
    });

    testWidgets('a missing actor reads Someone', (tester) async {
      await _pump(
        tester,
        prepare: (s, w) {
          s.addNotification(
            userId: w.users.amina.id,
            type: NotificationType.taskCompleted,
            teamId: w.teams.cafeAtlas.id,
          );
        },
      );
      expect(
        find.text('Someone completed a task in Café Atlas.'),
        findsOneWidget,
      );
    });

    testWidgets('an alert with no team reads your team and does not crash', (
      tester,
    ) async {
      await _pump(
        tester,
        prepare: (s, w) {
          s.addNotification(
            userId: w.users.amina.id,
            type: NotificationType.taskOverdue,
          );
        },
      );
      expect(find.text('A task in your team is overdue.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('an alert of an archived team keeps showing', (tester) async {
      await _pump(
        tester,
        prepare: (s, w) => s.archiveTeam(w.teams.finalYearProject.id),
      );
      expect(find.text('A task in your team is due soon.'), findsOneWidget);
      expect(_rows, findsNWidgets(8));
    });
  });

  group('mark all as read', () {
    testWidgets('reads everything, keeps the list, shows no empty view', (
      tester,
    ) async {
      await _pump(tester);
      expect(_markAllEnabled(tester), isTrue);

      await tester.tap(find.byKey(const ValueKey<String>('alerts-mark-all')));
      await tester.pumpAndSettle();

      expect(_rows, findsNWidgets(8));
      expect(_unreadMarks, findsNothing);
      expect(find.text('New'), findsNothing);
      expect(find.byKey(const ValueKey<String>('alerts-empty')), findsNothing);
      expect(find.text('You are all caught up'), findsNothing);
      expect(_markAllEnabled(tester), isFalse);
    });

    testWidgets('is disabled when nothing is unread', (tester) async {
      await _pump(tester, prepare: (s, w) => s.markAllRead(w.users.amina.id));
      expect(_rows, findsNWidgets(8));
      expect(_markAllEnabled(tester), isFalse);
    });

    testWidgets('a network failure keeps the unread marks and says so', (
      tester,
    ) async {
      final h = await _pump(tester);
      h.controls.failNext();

      await tester.tap(find.byKey(const ValueKey<String>('alerts-mark-all')));
      await _pumpFor(tester);

      expect(find.text(_networkMessage), findsOneWidget);
      expect(_unreadMarks, findsNWidgets(4));
      expect(_markAllEnabled(tester), isTrue);
    });
  });

  group('states', () {
    testWidgets('loading shows the skeleton, then the data', (tester) async {
      await _pump(
        tester,
        controls: MockControls(latency: const Duration(milliseconds: 300)),
        settle: false,
      );
      expect(find.byType(LoadingSkeleton), findsOneWidget);
      expect(_rows, findsNothing);

      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(find.byType(LoadingSkeleton), findsNothing);
      expect(_rows, findsNWidgets(8));
    });

    testWidgets('empty shows all caught up, with Mark all disabled', (
      tester,
    ) async {
      await _pump(tester, who: (u) => u.omar);

      expect(
        find.byKey(const ValueKey<String>('alerts-empty')),
        findsOneWidget,
      );
      expect(find.text('You are all caught up'), findsOneWidget);
      expect(
        find.text(
          'New assignments, reminders and overdue notices will appear here.',
        ),
        findsOneWidget,
      );
      expect(_rows, findsNothing);
      expect(_markAllEnabled(tester), isFalse);
    });

    testWidgets('a second account with no alerts gets the empty view', (
      tester,
    ) async {
      final h = await _pump(tester);
      expect(_rows, findsNWidgets(8));

      h.signInAs(h.world.users.omar);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('alerts-empty')),
        findsOneWidget,
      );
      expect(_rows, findsNothing);
      // Nothing of the first account is left on screen.
      expect(
        find.text('Sara assigned you a task in Café Atlas.'),
        findsNothing,
      );
    });

    testWidgets('switching to an account with alerts shows only its own', (
      tester,
    ) async {
      final h = await _pump(tester);
      final aminaIds = _aminaIds(h);

      h.signInAs(h.world.users.sara);
      await tester.pumpAndSettle();

      expect(_rows, findsNWidgets(2));
      for (final id in aminaIds) {
        expect(_row(id), findsNothing);
      }
    });

    testWidgets('error shows a message with Try again, then recovers', (
      tester,
    ) async {
      await _pump(tester, controls: MockControls.instant()..failNext());

      expect(
        find.byKey(const ValueKey<String>('alerts-load-error')),
        findsOneWidget,
      );
      expect(find.text(_networkMessage), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(_rows, findsNothing);
      expect(
        find.byKey(const ValueKey<String>('alerts-mark-all')),
        findsNothing,
      );

      await tester.tap(find.byKey(const ValueKey<String>('alerts-load-retry')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('alerts-load-error')),
        findsNothing,
      );
      expect(_rows, findsNWidgets(8));
    });

    testWidgets('pull to refresh brings in a new alert', (tester) async {
      final h = await _pump(tester);
      expect(find.text('Lina joined Study group.'), findsNothing);

      h.store.addNotification(
        userId: h.world.users.amina.id,
        type: NotificationType.memberJoined,
        teamId: h.world.teams.studyGroup.id,
        actorId: h.world.users.lina.id,
      );
      await tester.fling(
        find.byKey(const ValueKey<String>('alerts-list')),
        const Offset(0, _pullDistance),
        1000,
      );
      await tester.pumpAndSettle();

      expect(find.text('Lina joined Study group.'), findsOneWidget);
      expect(_rows, findsNWidgets(9));
    });

    testWidgets('pull to refresh works on the empty view too', (tester) async {
      final h = await _pump(tester, who: (u) => u.omar);
      h.store.addNotification(
        userId: h.world.users.omar.id,
        type: NotificationType.weeklySummary,
        teamId: h.world.teams.cafeAtlas.id,
      );

      await tester.fling(
        find.byKey(const ValueKey<String>('alerts-empty')),
        const Offset(0, _pullDistance),
        1000,
      );
      await tester.pumpAndSettle();

      expect(_rows, findsOneWidget);
      expect(find.byKey(const ValueKey<String>('alerts-empty')), findsNothing);
    });

    testWidgets('a failed refresh keeps the list and says so', (tester) async {
      final h = await _pump(tester);
      h.controls.failNext();

      await tester.fling(
        find.byKey(const ValueKey<String>('alerts-list')),
        const Offset(0, _pullDistance),
        1000,
      );
      await _pumpFor(tester, 2500);

      expect(_rows, findsNWidgets(8));
      expect(find.text(_networkMessage), findsOneWidget);
    });

    testWidgets('the back button goes home when there is nothing to pop', (
      tester,
    ) async {
      await _pump(tester);
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      expect(find.text('home-page'), findsOneWidget);
    });
  });

  group('tapping a row', () {
    testWidgets('member_joined marks it read and opens Team and roles', (
      tester,
    ) async {
      final h = await _pump(tester);
      final id = _aminaIds(h)[4];
      expect(find.byKey(ValueKey<String>('alert-unread-$id')), findsOneWidget);

      await tester.tap(_row(id));
      await tester.pumpAndSettle();

      expect(
        find.text('members-page:${h.world.teams.studyGroup.id}'),
        findsOneWidget,
      );
      expect(
        h.store.notificationsOf(h.world.users.amina.id)[4].readAt,
        isNotNull,
      );
    });

    testWidgets('a task alert is marked read and stays on the list', (
      tester,
    ) async {
      final h = await _pump(tester);
      final id = _aminaIds(h)[0];

      await tester.tap(_row(id));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('alerts-list')), findsOneWidget);
      expect(find.byKey(ValueKey<String>('alert-unread-$id')), findsNothing);
      expect(_unreadMarks, findsNWidgets(3));
      expect(_rows, findsNWidgets(8));
    });

    testWidgets('a weekly summary does not navigate', (tester) async {
      final h = await _pump(tester);
      await tester.tap(_row(_aminaIds(h)[5]));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('alerts-list')), findsOneWidget);
    });

    testWidgets('a read alert opens without marking anything again', (
      tester,
    ) async {
      final h = await _pump(tester);
      final id = _aminaIds(h)[3];
      final readAt = h.store.notificationsOf(h.world.users.amina.id)[3].readAt;

      await tester.tap(_row(id));
      await tester.pumpAndSettle();

      expect(h.store.notificationsOf(h.world.users.amina.id)[3].readAt, readAt);
    });

    testWidgets('after leaving the team the alert stays and nothing opens', (
      tester,
    ) async {
      final h = await _pump(
        tester,
        prepare: (s, w) =>
            s.removeMember(w.teams.studyGroup.id, w.users.amina.id),
      );
      final id = _aminaIds(h)[4];
      expect(find.text('نذير بوزيد joined Study group.'), findsOneWidget);

      await tester.tap(_row(id));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('alerts-list')), findsOneWidget);
      expect(find.textContaining('members-page'), findsNothing);
      expect(find.byKey(ValueKey<String>('alert-unread-$id')), findsNothing);
    });

    testWidgets('a failed mark-as-read says so and does not navigate', (
      tester,
    ) async {
      final h = await _pump(tester);
      final id = _aminaIds(h)[4];
      h.controls.failNext();

      await tester.tap(_row(id));
      await _pumpFor(tester);

      expect(find.text(_networkMessage), findsOneWidget);
      expect(find.textContaining('members-page'), findsNothing);
      expect(find.byKey(ValueKey<String>('alert-unread-$id')), findsOneWidget);

      await tester.tap(_row(id));
      await tester.pumpAndSettle();
      expect(
        find.text('members-page:${h.world.teams.studyGroup.id}'),
        findsOneWidget,
      );
    });
  });

  group('semantics', () {
    testWidgets('an unread alert says Unread, a read one says Read', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final h = await _pump(tester);
      final ids = _aminaIds(h);

      final unread = tester.getSemantics(_row(ids[0])).label;
      expect(unread, contains('Sara assigned you a task in Café Atlas.'));
      expect(unread, contains('2 hours ago'));
      expect(unread, endsWith('Unread'));

      final read = tester.getSemantics(_row(ids[3])).label;
      expect(read, endsWith('Read'));
      expect(read, isNot(contains('Unread')));
      handle.dispose();
    });

    testWidgets('meets the tap target and label guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, size: const Size(390, 844));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });

    testWidgets('the empty view meets the guidelines too', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, who: (u) => u.omar, size: const Size(390, 844));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });
  });

  group('Arabic', () {
    final ar = AppLocalizationsAr();
    const locale = Locale('ar');

    testWidgets('shows the Arabic texts, in the same order', (tester) async {
      await _pump(tester, locale: locale);

      expect(find.text(ar.notifications_alertsTitle), findsOneWidget);
      expect(find.text(ar.notifications_alertsSectionToday), findsOneWidget);
      expect(find.text(ar.notifications_alertsSectionEarlier), findsOneWidget);
      expect(
        find.text(ar.notifications_alertsTaskAssigned('Sara', 'Café Atlas')),
        findsOneWidget,
      );
      expect(find.text(ar.notifications_alertsNew), findsNWidgets(4));
      expect(find.text(ar.notifications_alertsHoursAgo(2)), findsOneWidget);
      expect(_rows, findsNWidgets(8));
    });

    testWidgets('mirrors: Mark all sits at the start edge, which is the left', (
      tester,
    ) async {
      await _pump(tester, locale: locale);
      final markAll = tester.getCenter(
        find.byKey(const ValueKey<String>('alerts-mark-all')),
      );
      expect(markAll.dx, lessThan(195));
    });

    testWidgets('in English Mark all sits on the right', (tester) async {
      await _pump(tester);
      final markAll = tester.getCenter(
        find.byKey(const ValueKey<String>('alerts-mark-all')),
      );
      expect(markAll.dx, greaterThan(195));
    });

    testWidgets('the spoken label says Unread in Arabic', (tester) async {
      final handle = tester.ensureSemantics();
      final h = await _pump(tester, locale: locale);
      final ids = _aminaIds(h);

      expect(
        tester.getSemantics(_row(ids[0])).label,
        contains(ar.notifications_alertsUnread),
      );
      expect(
        tester.getSemantics(_row(ids[3])).label,
        contains(ar.notifications_alertsRead),
      );
      handle.dispose();
    });

    testWidgets('the empty view reads in Arabic', (tester) async {
      await _pump(tester, who: (u) => u.omar, locale: locale);
      expect(find.text(ar.notifications_alertsEmptyTitle), findsOneWidget);
      expect(find.text(ar.notifications_alertsEmptyBody), findsOneWidget);
    });

    testWidgets('meets the guidelines in Arabic', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, locale: locale, size: const Size(390, 844));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });
  });

  group('small screens', () {
    void longNames(MockStore s, DemoWorld w) {
      final longTeam = s.createTeam(
        name: 'فريق Alpha 2026 للمشروع الطويل جدًا ' * 2 + 'Z',
        createdBy: w.users.amina.id,
      );
      final longActor = s.addUser(
        fullName: 'أحمد بن عبد الرحمن الطويل ${'Long-Name ' * 8}',
        email: 'long@tandem.example',
        password: demoPassword,
      );
      s.addNotification(
        userId: w.users.amina.id,
        type: NotificationType.taskAssigned,
        teamId: longTeam.id,
        actorId: longActor.id,
      );
    }

    for (final locale in <Locale>[
      const Locale('en'),
      const Locale('fr'),
      const Locale('ar'),
    ]) {
      for (final scale in <double>[1, 2]) {
        testWidgets(
          '${locale.languageCode}, 320x568 at text scale $scale: no overflow',
          (tester) async {
            await _pump(
              tester,
              size: const Size(320, 568),
              textScale: scale,
              locale: locale,
              prepare: longNames,
            );
            expect(tester.takeException(), isNull);
          },
        );

        testWidgets(
          '${locale.languageCode}, 320x568 at text scale $scale: the empty '
          'view does not overflow',
          (tester) async {
            await _pump(
              tester,
              who: (u) => u.omar,
              size: const Size(320, 568),
              textScale: scale,
              locale: locale,
            );
            expect(tester.takeException(), isNull);
          },
        );
      }
    }

    testWidgets('every row can be scrolled into view at 320x568, scale 2', (
      tester,
    ) async {
      final h = await _pump(tester, size: const Size(320, 568), textScale: 2);
      final last = _aminaIds(h).last;

      await tester.scrollUntilVisible(
        _row(last),
        200,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey<String>('alerts-list')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(_row(last), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a wide screen keeps the rows in a centred column', (
      tester,
    ) async {
      final h = await _pump(tester, size: const Size(1000, 900));
      final id = _aminaIds(h).first;
      expect(tester.getSize(_row(id)).width, lessThanOrEqualTo(520));
    });
  });
}

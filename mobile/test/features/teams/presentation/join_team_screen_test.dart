import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/domain/enums/notification_type.dart';
import 'package:tandem/core/mock/fixtures/demo_users.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/records/user_record.dart';
import 'package:tandem/core/permissions/role.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/features/teams/presentation/screens/join_team_screen.dart';
import 'package:tandem/l10n/app_localizations_ar.dart';

import 'teams_test_harness.dart';

const _networkMessage = 'No connection. Check your network and try again.';
const _invalid = 'This code is not valid. Check it and try again.';
const _already = 'You are already in this team.';

final Map<String, WidgetBuilder> _realJoin = <String, WidgetBuilder>{
  RouteNames.joinTeam: (_) => const JoinTeamScreen(),
};

Finder get _codeKey => find.byKey(const ValueKey<String>('join-code'));
Finder get _linkKey => find.byKey(const ValueKey<String>('join-link'));
Finder get _codeField =>
    find.descendant(of: _codeKey, matching: find.byType(TextField));
Finder get _linkField =>
    find.descendant(of: _linkKey, matching: find.byType(TextField));

String _typed(WidgetTester tester, Finder field) =>
    tester.widget<TextField>(field).controller!.text;

Future<TeamsHarness> _pumpJoin(
  WidgetTester tester, {
  UserRecord Function(DemoUsers users)? who,
  Locale? locale,
  Size size = const Size(390, 844),
  double textScale = 1,
  MockControls? controls,
}) => pumpTeams(
  tester,
  initialLocation: RouteNames.joinTeam,
  signInAs: who ?? (u) => u.amina,
  locale: locale,
  size: size,
  textScale: textScale,
  controls: controls,
  screens: _realJoin,
);

Future<void> _join(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Join team'));
  await tester.tap(find.text('Join team'));
  await tester.pumpAndSettle();
}

void main() {
  group('screen 018', () {
    testWidgets('shows the heading, both fields and the action', (
      tester,
    ) async {
      await _pumpJoin(tester);

      expect(find.text('Join a team'), findsOneWidget);
      expect(
        find.text(
          'Type the six-character code from your team, or paste the invite link.',
        ),
        findsOneWidget,
      );
      expect(find.text('Invite code'), findsOneWidget);
      expect(find.text('For example QX47MP'), findsOneWidget);
      expect(find.text('or'), findsOneWidget);
      expect(find.text('Invite link'), findsOneWidget);
      expect(find.text('Paste the link here'), findsOneWidget);
      expect(find.text('Join team'), findsOneWidget);
    });

    testWidgets('both fields are typed left to right', (tester) async {
      await _pumpJoin(tester);
      expect(
        tester.widget<TextField>(_codeField).textDirection,
        TextDirection.ltr,
      );
      expect(
        tester.widget<TextField>(_linkField).textDirection,
        TextDirection.ltr,
      );
    });

    testWidgets('an empty form shows the code message and joins nothing', (
      tester,
    ) async {
      final h = await _pumpJoin(tester);
      final before = h.store.teamsOf(h.world.users.amina.id).length;

      await _join(tester);

      expect(find.text(_invalid), findsOneWidget);
      expect(find.text('You joined Volunteers Oran'), findsNothing);
      expect(h.store.teamsOf(h.world.users.amina.id), hasLength(before));
    });

    for (final code in <String>['AB10OI', 'ABCDE', 'ZZZZZZ']) {
      testWidgets('"$code" shows the same message', (tester) async {
        await _pumpJoin(tester);

        await tester.enterText(_codeKey, code);
        await _join(tester);

        expect(find.text(_invalid), findsOneWidget);
        expect(
          find.descendant(of: _codeKey, matching: find.text(_invalid)),
          findsOneWidget,
        );
      });
    }

    testWidgets('typing again removes the message', (tester) async {
      await _pumpJoin(tester);

      await _join(tester);
      expect(find.text(_invalid), findsOneWidget);

      await tester.enterText(_codeKey, 'H');
      await tester.pump();
      expect(find.text(_invalid), findsNothing);
    });

    testWidgets('a team the person is already in shows its own message', (
      tester,
    ) async {
      final h = await _pumpJoin(tester);
      final members = h.store.memberCount(h.world.teams.finalYearProject.id);

      await tester.enterText(_codeKey, 'QX47MP');
      await _join(tester);

      expect(find.text(_already), findsOneWidget);
      expect(
        find.descendant(of: _codeKey, matching: find.text(_already)),
        findsOneWidget,
      );
      expect(h.store.memberCount(h.world.teams.finalYearProject.id), members);
    });

    testWidgets('a messy code joins, tells the Admin and opens "You joined"', (
      tester,
    ) async {
      final h = await _pumpJoin(tester);
      final oran = h.world.teams.volunteersOran;
      final lina = h.world.users.lina.id;
      final before = h.store
          .notificationsOf(lina)
          .where((n) => n.type == NotificationType.memberJoined)
          .length;

      await tester.enterText(_codeKey, ' ht6-nq2 ');
      await _join(tester);

      expect(find.text('You joined Volunteers Oran'), findsOneWidget);
      expect(find.text('Member'), findsOneWidget);
      expect(
        find.text(
          'You are a Member. Tasks assigned to you will appear in your list.',
        ),
        findsOneWidget,
      );
      expect(
        h.store.findMembership(oran.id, h.world.users.amina.id)?.role,
        Role.member,
      );
      final after = h.store
          .notificationsOf(lina)
          .where((n) => n.type == NotificationType.memberJoined)
          .length;
      expect(after, before + 1);

      final active = h.container.read(activeTeamProvider);
      expect(active.status, ActiveTeamStatus.selected);
      expect(active.teamId, oran.id);
      expect(active.role, Role.member);
    });

    testWidgets('a pasted invite link joins when the code is empty', (
      tester,
    ) async {
      final h = await _pumpJoin(tester, who: (u) => u.omar);

      await tester.enterText(_linkKey, 'https://tandem.example/join/HT6NQ2');
      await _join(tester);

      expect(find.text('You joined Volunteers Oran'), findsOneWidget);
      expect(h.store.teamsOf(h.world.users.omar.id), hasLength(1));
    });

    testWidgets('a bad link shows the message under the link field', (
      tester,
    ) async {
      await _pumpJoin(tester);

      await tester.enterText(_linkKey, 'tandem.example/join/NOPE');
      await _join(tester);

      expect(
        find.descendant(of: _linkKey, matching: find.text(_invalid)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: _codeKey, matching: find.text(_invalid)),
        findsNothing,
      );
    });

    testWidgets('the done key on the link field submits', (tester) async {
      final h = await _pumpJoin(tester, who: (u) => u.omar);

      await tester.enterText(_linkKey, 'tandem.example/join/HT6NQ2');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.text('You joined Volunteers Oran'), findsOneWidget);
      expect(h.store.teamsOf(h.world.users.omar.id), hasLength(1));
    });

    testWidgets('the next key on the code field moves to the link field', (
      tester,
    ) async {
      await _pumpJoin(tester);

      await tester.enterText(_codeKey, 'HT6');
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pump();

      expect(tester.widget<TextField>(_linkField).focusNode!.hasFocus, isTrue);
    });

    testWidgets('a network failure shows a banner, keeps the form, retries', (
      tester,
    ) async {
      final h = await _pumpJoin(
        tester,
        controls: MockControls(latency: Duration.zero, failNetwork: true),
      );

      await tester.enterText(_codeKey, 'HT6NQ2');
      await _join(tester);

      expect(find.text(_networkMessage), findsOneWidget);
      expect(find.text('You joined Volunteers Oran'), findsNothing);
      expect(_typed(tester, _codeField), 'HT6NQ2');
      expect(
        h.store.findMembership(
          h.world.teams.volunteersOran.id,
          h.world.users.amina.id,
        ),
        isNull,
      );

      h.controls.failNetwork = false;
      await _join(tester);
      expect(find.text('You joined Volunteers Oran'), findsOneWidget);
    });

    // Regression for lesson 1: a banner above the fields must not make the
    // field lose its state, so text typed after the banner appears is kept.
    testWidgets('the code field keeps working after the banner appears', (
      tester,
    ) async {
      final h = await _pumpJoin(tester);

      h.controls.failNext();
      await tester.enterText(_codeKey, 'HT6NQ2');
      await _join(tester);
      expect(find.text(_networkMessage), findsOneWidget);

      await tester.enterText(_codeKey, 'ht6nq2');
      await tester.pump();
      // Typing removed the banner, which sat above the field.
      expect(find.text(_networkMessage), findsNothing);
      expect(_typed(tester, _codeField), 'ht6nq2');

      await _join(tester);
      expect(find.text('You joined Volunteers Oran'), findsOneWidget);
    });

    testWidgets('while joining: loading button, disabled fields, no double', (
      tester,
    ) async {
      final h = await _pumpJoin(
        tester,
        controls: MockControls(latency: const Duration(milliseconds: 300)),
      );
      final lina = h.world.users.lina.id;
      final before = h.store
          .notificationsOf(lina)
          .where((n) => n.type == NotificationType.memberJoined)
          .length;

      await tester.enterText(_codeKey, 'HT6NQ2');
      await tester.tap(find.text('Join team'));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(tester.widget<TextField>(_codeField).enabled, isFalse);
      expect(tester.widget<TextField>(_linkField).enabled, isFalse);

      await tester.tap(find.byType(CircularProgressIndicator));
      await tester.pump();

      // Joining takes 300 ms. Then "You joined" loads the team, which takes
      // another 300 ms. pumpAndSettle does not wait for a timer when no frame
      // is pending, so each wait is pumped on purpose.
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('You joined Volunteers Oran'), findsOneWidget);
      final after = h.store
          .notificationsOf(lina)
          .where((n) => n.type == NotificationType.memberJoined)
          .length;
      expect(after, before + 1);
    });

    testWidgets('back from the first screen goes to team setup', (
      tester,
    ) async {
      await _pumpJoin(tester, who: (u) => u.omar);

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Set up your team'), findsOneWidget);
    });

    testWidgets('team setup leads here and back again', (tester) async {
      await pumpTeams(
        tester,
        initialLocation: RouteNames.teamSetup,
        signInAs: (u) => u.omar,
        screens: _realJoin,
      );

      await tester.tap(find.text('Join with a code'));
      await tester.pumpAndSettle();
      expect(find.text('Join a team'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Set up your team'), findsOneWidget);
    });

    testWidgets('someone signed out is sent to sign-in', (tester) async {
      await pumpTeams(
        tester,
        initialLocation: RouteNames.joinTeam,
        screens: _realJoin,
      );
      expect(find.text('sign-in-page'), findsOneWidget);
    });
  });

  group('Arabic (screen 074)', () {
    final ar = AppLocalizationsAr();

    testWidgets('shows Arabic copy in right-to-left order', (tester) async {
      await _pumpJoin(tester, locale: const Locale('ar'));

      expect(find.text(ar.teams_joinTitle), findsOneWidget);
      expect(find.text(ar.teams_joinSubtitle), findsOneWidget);
      expect(find.text(ar.teams_joinLinkLabel), findsOneWidget);
      expect(find.text(ar.teams_joinOr), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.text(ar.teams_joinTitle))),
        TextDirection.rtl,
      );
    });

    testWidgets('the fields stay left to right', (tester) async {
      await _pumpJoin(tester, locale: const Locale('ar'));
      expect(
        tester.widget<TextField>(_codeField).textDirection,
        TextDirection.ltr,
      );
      expect(
        tester.widget<TextField>(_linkField).textDirection,
        TextDirection.ltr,
      );
    });

    testWidgets('joins and shows the Arabic "You joined" screen', (
      tester,
    ) async {
      await _pumpJoin(tester, locale: const Locale('ar'));

      await tester.enterText(_codeKey, 'HT6NQ2');
      await tester.tap(find.text(ar.teams_joinAction));
      await tester.pumpAndSettle();

      expect(
        find.text(ar.teams_joinedHeading('Volunteers Oran')),
        findsOneWidget,
      );
      expect(find.text(ar.teams_joinedMemberNote), findsOneWidget);
    });
  });

  group('layout and accessibility', () {
    for (final scale in <double>[1, 2]) {
      testWidgets('320x568 at text scale $scale: no overflow', (tester) async {
        await _pumpJoin(tester, size: const Size(320, 568), textScale: scale);
        expect(tester.takeException(), isNull);
        expect(find.text('Join team'), findsOneWidget);
      });

      testWidgets('Arabic, 320x568 at text scale $scale: no overflow', (
        tester,
      ) async {
        await _pumpJoin(
          tester,
          size: const Size(320, 568),
          textScale: scale,
          locale: const Locale('ar'),
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('a wide screen keeps the content in a centred column', (
      tester,
    ) async {
      await _pumpJoin(tester, size: const Size(1000, 800));
      expect(tester.getSize(_codeKey).width, lessThanOrEqualTo(520));
    });

    testWidgets('meets the tap target and label guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await _pumpJoin(tester);
      // Tap targets are 44 points (AppSpacing.minTap), so the iOS guideline.
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });

    testWidgets('the heading and the button are announced', (tester) async {
      final handle = tester.ensureSemantics();
      await _pumpJoin(tester);

      expect(find.bySemanticsLabel('Join a team'), findsOneWidget);
      expect(find.bySemanticsLabel('Join team'), findsOneWidget);
      handle.dispose();
    });
  });
}

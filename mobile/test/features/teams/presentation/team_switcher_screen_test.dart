import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/domain/enums/team_purpose.dart';
import 'package:tandem/core/mock/fixtures/demo_users.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/records/user_record.dart';
import 'package:tandem/core/permissions/role.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/features/teams/data/team_repository.dart';
import 'package:tandem/features/teams/presentation/screens/team_switcher_screen.dart';
import 'package:tandem/features/teams/presentation/state/my_teams_controller.dart';
import 'package:tandem/l10n/app_localizations_ar.dart';

import 'teams_test_harness.dart';

const _networkMessage = 'No connection. Check your network and try again.';

final Map<String, WidgetBuilder> _realSwitcher = <String, WidgetBuilder>{
  RouteNames.teamSwitcher: (_) => const TeamSwitcherScreen(),
};

Future<TeamsHarness> _pumpSwitcher(
  WidgetTester tester, {
  UserRecord Function(DemoUsers users)? who,
  Locale? locale,
  Size size = const Size(390, 844),
  double textScale = 1,
  MockControls? controls,
}) => pumpTeams(
  tester,
  initialLocation: RouteNames.teamSwitcher,
  signInAs: who ?? (u) => u.amina,
  locale: locale,
  size: size,
  textScale: textScale,
  controls: controls,
  screens: _realSwitcher,
);

Finder _row(String teamId) =>
    find.byKey(ValueKey<String>('switcher-team-$teamId'));

void main() {
  group('screen 020', () {
    testWidgets('lists every team with role and member count', (tester) async {
      final h = await _pumpSwitcher(tester);
      final mine = h.store.teamsOf(h.world.users.amina.id);

      expect(find.text('Your teams'), findsOneWidget);
      for (final entry in mine) {
        expect(_row(entry.team.id), findsOneWidget);
        expect(find.text(entry.team.name), findsOneWidget);
        final role = switch (entry.membership.role) {
          Role.admin => 'Admin',
          Role.manager => 'Manager',
          Role.member => 'Member',
        };
        final count = h.store.memberCount(entry.team.id);
        expect(find.text('$role, $count members'), findsWidgets);
      }
      expect(find.text('Create or join a team'), findsOneWidget);
      // A team she is not in is not listed.
      expect(find.text('Volunteers Oran'), findsNothing);
    });

    testWidgets('keeps the order of the memberships, oldest first', (
      tester,
    ) async {
      final h = await _pumpSwitcher(tester);
      final names = h.store
          .teamsOf(h.world.users.amina.id)
          .map((e) => e.team.name)
          .toList();

      final tops = <double>[
        for (final name in names) tester.getTopLeft(find.text(name)).dy,
      ];
      final sorted = List<double>.of(tops)..sort();
      expect(tops, sorted);
    });

    testWidgets('opening it resolves the active team and marks it', (
      tester,
    ) async {
      final h = await _pumpSwitcher(tester);
      final first = h.store.teamsOf(h.world.users.amina.id).first;

      final active = h.container.read(activeTeamProvider);
      expect(active.status, ActiveTeamStatus.selected);
      expect(active.teamId, first.team.id);
      expect(find.text('Current team'), findsOneWidget);
    });

    testWidgets('only the current team is announced as current', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final h = await _pumpSwitcher(tester);
      final cafe = h.world.teams.cafeAtlas;
      await tester.tap(_row(cafe.id));
      await tester.pumpAndSettle();
      expect(find.text('home-page'), findsOneWidget);

      h.router.go(RouteNames.teamSwitcher);
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsLabel(RegExp('Café Atlas.*Current team')),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(RegExp('Current team')), findsOneWidget);
      handle.dispose();
    });

    testWidgets('tapping a team makes it active and opens home', (
      tester,
    ) async {
      final h = await _pumpSwitcher(tester);
      final cafe = h.world.teams.cafeAtlas;

      await tester.tap(_row(cafe.id));
      await tester.pumpAndSettle();

      expect(find.text('home-page'), findsOneWidget);
      final active = h.container.read(activeTeamProvider);
      expect(active.teamId, cafe.id);
      expect(active.role, Role.manager);
      expect(active.teamName, 'Café Atlas');
    });

    testWidgets('the add-team row opens team setup, back returns', (
      tester,
    ) async {
      await _pumpSwitcher(tester);

      await tester.tap(find.text('Create or join a team'));
      await tester.pumpAndSettle();
      expect(find.text('Set up your team'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Your teams'), findsOneWidget);
    });

    testWidgets('a person with no team sees only the add-team row', (
      tester,
    ) async {
      await _pumpSwitcher(tester, who: (u) => u.omar);

      expect(find.text('Create or join a team'), findsOneWidget);
      expect(find.byType(ListView), findsOneWidget);
      expect(find.textContaining(' members'), findsNothing);
    });

    testWidgets('many teams scroll, and the last one can be chosen', (
      tester,
    ) async {
      final h = await _pumpSwitcher(
        tester,
        who: (u) => u.omar,
        size: const Size(320, 568),
      );
      for (var i = 1; i <= 12; i++) {
        h.store.createTeam(
          name: 'Team $i',
          createdBy: h.world.users.omar.id,
          purpose: TeamPurpose.other,
        );
      }
      h.container.invalidate(myTeamsControllerProvider);
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Team 12'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Team 12'));
      await tester.pumpAndSettle();

      expect(find.text('home-page'), findsOneWidget);
      expect(h.container.read(activeTeamProvider).teamName, 'Team 12');
    });

    testWidgets('a role changed since the last load is picked up', (
      tester,
    ) async {
      final h = await _pumpSwitcher(tester);
      final study = h.world.teams.studyGroup;
      final amina = h.world.users.amina.id;

      // She is an Admin of the Study group (Ines is the second Admin).
      final team = await h.container
          .read(teamRepositoryProvider)
          .getTeam(userId: amina, teamId: study.id);
      h.container.read(activeTeamProvider.notifier).select(team);
      expect(h.container.read(activeTeamProvider).role, Role.admin);

      h.store.changeRole(study.id, amina, Role.member);
      h.router.push(RouteNames.teamSwitcher);
      await tester.pumpAndSettle();

      final active = h.container.read(activeTeamProvider);
      expect(active.teamId, study.id);
      expect(active.role, Role.member);
    });

    testWidgets('a failed refresh keeps the list on screen', (tester) async {
      final h = await _pumpSwitcher(tester);
      expect(find.text('Café Atlas'), findsOneWidget);

      h.controls.failNetwork = true;
      h.router.push(RouteNames.teamSwitcher);
      await tester.pumpAndSettle();

      expect(find.text('Café Atlas'), findsWidgets);
      expect(
        find.byKey(const ValueKey<String>('teams-load-error')),
        findsNothing,
      );
    });

    testWidgets('a load failure shows a banner, and retry works', (
      tester,
    ) async {
      final h = await _pumpSwitcher(
        tester,
        controls: MockControls(latency: Duration.zero, failNetwork: true),
      );
      expect(find.text(_networkMessage), findsOneWidget);
      expect(find.text('Café Atlas'), findsNothing);

      h.controls.failNetwork = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(find.text('Café Atlas'), findsOneWidget);
      expect(find.text(_networkMessage), findsNothing);
    });

    testWidgets('someone signed out is sent to sign-in', (tester) async {
      await pumpTeams(
        tester,
        initialLocation: RouteNames.teamSwitcher,
        screens: _realSwitcher,
      );
      expect(find.text('sign-in-page'), findsOneWidget);
    });
  });

  group('Arabic (screen 079)', () {
    final ar = AppLocalizationsAr();

    testWidgets('shows Arabic copy in right-to-left order', (tester) async {
      await _pumpSwitcher(tester, locale: const Locale('ar'));

      expect(find.text(ar.teams_switcherTitle), findsOneWidget);
      expect(find.text(ar.teams_switcherAddTeam), findsOneWidget);
      expect(find.text(ar.teams_switcherCurrent), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.text(ar.teams_switcherTitle))),
        TextDirection.rtl,
      );
    });

    testWidgets('a mixed Arabic and Latin team name does not break the row', (
      tester,
    ) async {
      final h = await _pumpSwitcher(
        tester,
        who: (u) => u.omar,
        locale: const Locale('ar'),
        size: const Size(320, 568),
      );
      h.store.createTeam(
        name: 'فريق Alpha 2026 للمشروع',
        createdBy: h.world.users.omar.id,
      );
      h.container.invalidate(myTeamsControllerProvider);
      await tester.pumpAndSettle();

      expect(find.text('فريق Alpha 2026 للمشروع'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('layout and accessibility', () {
    for (final locale in <Locale>[const Locale('en'), const Locale('ar')]) {
      for (final scale in <double>[1, 2]) {
        testWidgets(
          '${locale.languageCode}, 320x568 at text scale $scale: no overflow',
          (tester) async {
            await _pumpSwitcher(
              tester,
              size: const Size(320, 568),
              textScale: scale,
              locale: locale,
            );
            expect(tester.takeException(), isNull);
          },
        );
      }
    }

    testWidgets('a wide screen keeps the rows in a centred column', (
      tester,
    ) async {
      final h = await _pumpSwitcher(tester, size: const Size(1000, 800));
      final first = h.store.teamsOf(h.world.users.amina.id).first.team.id;
      expect(tester.getSize(_row(first)).width, lessThanOrEqualTo(520));
    });

    testWidgets('meets the tap target and label guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await _pumpSwitcher(tester);
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });

    testWidgets('rows are announced with name, role and members', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final h = await _pumpSwitcher(tester);
      final cafe = h.world.teams.cafeAtlas;
      final count = h.store.memberCount(cafe.id);

      expect(
        find.bySemanticsLabel('Café Atlas. Manager, $count members'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Create or join a team'), findsOneWidget);
      handle.dispose();
    });
  });
}

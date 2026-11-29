import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/features/teams/data/team_repository.dart';
import 'package:tandem/l10n/app_localizations_ar.dart';

import 'teams_test_harness.dart';

const _networkMessage = 'No connection. Check your network and try again.';

Future<void> _selectActive(
  TeamsHarness h, {
  required String userId,
  required String teamId,
}) async {
  final team = await h.container
      .read(teamRepositoryProvider)
      .getTeam(userId: userId, teamId: teamId);
  h.container.read(activeTeamProvider.notifier).select(team);
}

void main() {
  group('screen 045', () {
    testWidgets('a Member sees the design copy and no back button', (
      tester,
    ) async {
      final h = await pumpTeams(
        tester,
        initialLocation: RouteNames.teamSwitcher,
        signInAs: (u) => u.nadir,
      );
      h.router.go(RouteNames.joinedTeam(h.world.teams.neighbourhoodCleanup.id));
      await tester.pumpAndSettle();

      expect(find.text('You joined Neighbourhood cleanup'), findsOneWidget);
      expect(find.text('Member'), findsOneWidget);
      expect(
        find.text(
          'You are a Member. Tasks assigned to you will appear in your list.',
        ),
        findsOneWidget,
      );
      expect(find.text('See the team'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);
    });

    testWidgets('another role gets the general sentence', (tester) async {
      final h = await pumpTeams(
        tester,
        initialLocation: RouteNames.teamSwitcher,
        signInAs: (u) => u.amina,
      );
      h.router.go(RouteNames.joinedTeam(h.world.teams.cafeAtlas.id));
      await tester.pumpAndSettle();

      expect(find.text('You joined Café Atlas'), findsOneWidget);
      expect(find.text('Manager'), findsOneWidget);
      expect(find.text('You joined Café Atlas as Manager.'), findsOneWidget);
    });

    testWidgets('"See the team" opens Team and roles', (tester) async {
      final h = await pumpTeams(
        tester,
        initialLocation: RouteNames.teamSwitcher,
        signInAs: (u) => u.nadir,
      );
      final team = h.world.teams.neighbourhoodCleanup;
      await _selectActive(h, userId: h.world.users.nadir.id, teamId: team.id);
      h.router.go(RouteNames.joinedTeam(team.id));
      await tester.pumpAndSettle();

      await tester.tap(find.text('See the team'));
      await tester.pumpAndSettle();

      expect(find.text('members-page'), findsOneWidget);
    });

    testWidgets('a team the person is not in shows a way out, not data', (
      tester,
    ) async {
      final h = await pumpTeams(
        tester,
        initialLocation: RouteNames.teamSwitcher,
        signInAs: (u) => u.amina,
      );
      h.router.go(RouteNames.joinedTeam(h.world.teams.volunteersOran.id));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('teams-load-error')),
        findsOneWidget,
      );
      expect(find.text('You joined Volunteers Oran'), findsNothing);
      expect(find.text('Try again'), findsOneWidget);

      await tester.tap(find.text('Your teams'));
      await tester.pumpAndSettle();
      expect(find.text('switcher-page'), findsOneWidget);
    });

    testWidgets('a network failure can be retried', (tester) async {
      final h = await pumpTeams(
        tester,
        initialLocation: RouteNames.teamSwitcher,
        signInAs: (u) => u.nadir,
        controls: MockControls(latency: Duration.zero, failNetwork: true),
      );
      h.router.go(RouteNames.joinedTeam(h.world.teams.neighbourhoodCleanup.id));
      await tester.pumpAndSettle();
      expect(find.text(_networkMessage), findsOneWidget);

      h.controls.failNetwork = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(find.text('You joined Neighbourhood cleanup'), findsOneWidget);
    });

    testWidgets('someone signed out is sent to sign-in', (tester) async {
      final h = await pumpTeams(
        tester,
        initialLocation: RouteNames.teamSwitcher,
      );
      h.router.go(RouteNames.joinedTeam('any'));
      await tester.pumpAndSettle();
      expect(find.text('sign-in-page'), findsOneWidget);
    });
  });

  group('Arabic (screen 075)', () {
    final ar = AppLocalizationsAr();

    testWidgets('shows the Arabic copy in right-to-left order', (tester) async {
      final h = await pumpTeams(
        tester,
        initialLocation: RouteNames.teamSwitcher,
        signInAs: (u) => u.nadir,
        locale: const Locale('ar'),
      );
      h.router.go(RouteNames.joinedTeam(h.world.teams.neighbourhoodCleanup.id));
      await tester.pumpAndSettle();

      final heading = ar.teams_joinedHeading('Neighbourhood cleanup');
      expect(find.text(heading), findsOneWidget);
      expect(find.text(ar.teams_roleMember), findsOneWidget);
      expect(find.text(ar.teams_joinedMemberNote), findsOneWidget);
      expect(find.text(ar.teams_joinedSeeTeam), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.text(heading))),
        TextDirection.rtl,
      );
    });
  });

  group('layout and accessibility', () {
    for (final locale in <Locale>[const Locale('en'), const Locale('ar')]) {
      for (final scale in <double>[1, 2]) {
        testWidgets(
          '${locale.languageCode}, 320x568 at text scale $scale: no overflow',
          (tester) async {
            final h = await pumpTeams(
              tester,
              initialLocation: RouteNames.teamSwitcher,
              signInAs: (u) => u.nadir,
              size: const Size(320, 568),
              textScale: scale,
              locale: locale,
            );
            h.router.go(
              RouteNames.joinedTeam(h.world.teams.neighbourhoodCleanup.id),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          },
        );
      }
    }

    testWidgets('meets the tap target and label guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      final h = await pumpTeams(
        tester,
        initialLocation: RouteNames.teamSwitcher,
        signInAs: (u) => u.nadir,
      );
      h.router.go(RouteNames.joinedTeam(h.world.teams.neighbourhoodCleanup.id));
      await tester.pumpAndSettle();

      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });

    testWidgets('the heading and the button are announced', (tester) async {
      final handle = tester.ensureSemantics();
      final h = await pumpTeams(
        tester,
        initialLocation: RouteNames.teamSwitcher,
        signInAs: (u) => u.nadir,
      );
      h.router.go(RouteNames.joinedTeam(h.world.teams.neighbourhoodCleanup.id));
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsLabel('You joined Neighbourhood cleanup'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('See the team'), findsOneWidget);
      handle.dispose();
    });
  });
}

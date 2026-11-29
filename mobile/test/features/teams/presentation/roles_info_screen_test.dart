import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/features/teams/data/team_repository.dart';
import 'package:tandem/l10n/app_localizations_ar.dart';

import 'teams_test_harness.dart';

Future<TeamsHarness> _pump(
  WidgetTester tester, {
  Locale? locale,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  final h = await pumpTeams(
    tester,
    initialLocation: RouteNames.teamSwitcher,
    signInAs: (u) => u.amina,
    locale: locale,
    size: size,
    textScale: textScale,
  );
  final team = await h.container
      .read(teamRepositoryProvider)
      .getTeam(
        userId: h.world.users.amina.id,
        teamId: h.world.teams.finalYearProject.id,
      );
  h.container.read(activeTeamProvider.notifier).select(team);
  h.router.go(RouteNames.rolesInfo);
  await tester.pumpAndSettle();
  return h;
}

void main() {
  group('screen 021', () {
    testWidgets('explains the three roles', (tester) async {
      await _pump(tester);

      expect(find.text('What each role can do'), findsOneWidget);
      expect(
        find.text(
          'Every team keeps at least one Admin. Roles are checked on the '
          'server, not only hidden in the app.',
        ),
        findsOneWidget,
      );
      expect(find.text('Admin'), findsOneWidget);
      expect(find.text('Manager'), findsOneWidget);
      expect(find.text('Member'), findsOneWidget);
      expect(
        find.textContaining('Admins can do everything a Manager can'),
        findsOneWidget,
      );
      expect(find.textContaining('Managers can create tasks'), findsOneWidget);
      expect(find.textContaining('Members can see the team'), findsOneWidget);
    });

    testWidgets('back with nothing to go back to opens home', (tester) async {
      await _pump(tester);

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      expect(find.text('home-page'), findsOneWidget);
    });

    testWidgets('each role card is read as one phrase', (tester) async {
      await _pump(tester);
      final handle = tester.ensureSemantics();

      expect(
        find.bySemanticsLabel(RegExp(r'^Manager\. Managers can create tasks')),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('Arabic copy in right-to-left order', (tester) async {
      final ar = AppLocalizationsAr();
      await _pump(tester, locale: const Locale('ar'));

      expect(find.text(ar.teams_rolesInfoTitle), findsOneWidget);
      expect(find.text(ar.teams_rolesInfoIntro), findsOneWidget);
      expect(find.text(ar.teams_rolesInfoAdminCan), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.text(ar.teams_rolesInfoTitle))),
        TextDirection.rtl,
      );
    });

    for (final locale in <Locale>[const Locale('en'), const Locale('ar')]) {
      for (final scale in <double>[1, 2]) {
        testWidgets(
          '${locale.languageCode}, 320x568 at text scale $scale: no overflow',
          (tester) async {
            await _pump(
              tester,
              locale: locale,
              size: const Size(320, 568),
              textScale: scale,
            );
            expect(tester.takeException(), isNull);
          },
        );
      }
    }

    testWidgets('tap targets and labels', (tester) async {
      await _pump(tester);
      final handle = tester.ensureSemantics();
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });
  });
}

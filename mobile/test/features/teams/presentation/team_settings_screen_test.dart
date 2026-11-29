import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/features/teams/data/team_repository.dart';
import 'package:tandem/l10n/app_localizations_ar.dart';

import 'invite_test_support.dart';
import 'teams_test_harness.dart';

const _networkMessage = 'No connection. Check your network and try again.';
const _nameError = 'Enter a team name (1 to 80 characters).';

Finder get _nameKey => find.byKey(const ValueKey<String>('team-settings-name'));
Finder get _nameField =>
    find.descendant(of: _nameKey, matching: find.byType(TextField));

String _typed(WidgetTester tester) =>
    tester.widget<TextField>(_nameField).controller!.text;

Future<TeamsHarness> _open(
  WidgetTester tester, {
  bool admin = true,
  Locale? locale,
  Size size = const Size(390, 844),
  double textScale = 1,
}) => pumpTeamScreen(
  tester,
  who: (u) => u.amina,
  team: (t) => admin ? t.finalYearProject : t.cafeAtlas,
  route: RouteNames.teamSettings,
  locale: locale,
  size: size,
  textScale: textScale,
);

Future<String> _storedName(TeamsHarness h, String teamId) async =>
    (await h.container
            .read(teamRepositoryProvider)
            .getTeam(userId: h.world.users.amina.id, teamId: teamId))
        .name;

void main() {
  group('screen 046: team settings', () {
    testWidgets('shows the name of the team and Save changes', (tester) async {
      await _open(tester);

      expect(find.text('Team settings'), findsOneWidget);
      expect(find.text('Team name'), findsOneWidget);
      expect(_typed(tester), 'Final-year project');
      expect(find.text('Save changes'), findsOneWidget);
    });

    testWidgets('saving renames the team and the active team', (tester) async {
      final h = await _open(tester);
      final id = h.world.teams.finalYearProject.id;

      await tester.enterText(_nameField, '  Capstone 2027  ');
      await tapKey(tester, 'team-settings-save');

      expect(find.text('Team updated'), findsOneWidget);
      expect(await _storedName(h, id), 'Capstone 2027');
      expect(h.container.read(activeTeamProvider).teamName, 'Capstone 2027');
      expect(tester.takeException(), isNull);
    });

    testWidgets('an empty name shows an error and saves nothing', (
      tester,
    ) async {
      final h = await _open(tester);
      final id = h.world.teams.finalYearProject.id;

      await tester.enterText(_nameField, '   ');
      await tapKey(tester, 'team-settings-save');

      expect(find.text(_nameError), findsOneWidget);
      expect(find.text('Team updated'), findsNothing);
      expect(await _storedName(h, id), 'Final-year project');

      // Typing again clears the message.
      await tester.enterText(_nameField, 'A');
      await tester.pump();
      expect(find.text(_nameError), findsNothing);
    });

    testWidgets('a name of 81 characters is refused, 80 is accepted', (
      tester,
    ) async {
      final h = await _open(tester);
      final id = h.world.teams.finalYearProject.id;

      await tester.enterText(_nameField, 'a' * 81);
      await tapKey(tester, 'team-settings-save');
      expect(find.text(_nameError), findsOneWidget);
      expect(await _storedName(h, id), 'Final-year project');

      await tester.enterText(_nameField, 'a' * 80);
      await tapKey(tester, 'team-settings-save');
      expect(find.text(_nameError), findsNothing);
      expect(await _storedName(h, id), 'a' * 80);
    });

    testWidgets('a network error keeps the text and a second try works', (
      tester,
    ) async {
      final h = await _open(tester);
      final id = h.world.teams.finalYearProject.id;

      await tester.enterText(_nameField, 'Capstone 2027');
      failNextCall(h.controls);
      await tapKey(tester, 'team-settings-save');

      expect(find.text(_networkMessage), findsOneWidget);
      expect(_typed(tester), 'Capstone 2027');
      expect(await _storedName(h, id), 'Final-year project');

      await tapKey(tester, 'team-settings-save');

      expect(find.text(_networkMessage), findsNothing);
      expect(find.text('Team updated'), findsOneWidget);
      expect(await _storedName(h, id), 'Capstone 2027');
    });

    testWidgets('a Manager is sent to Team and roles', (tester) async {
      await _open(tester, admin: false);

      expect(find.text('members-page'), findsOneWidget);
      expect(find.text('Save changes'), findsNothing);
    });

    testWidgets('an Admin reaches it from Team and roles', (tester) async {
      await pumpTeamScreen(
        tester,
        who: (u) => u.amina,
        team: (t) => t.finalYearProject,
        route: RouteNames.teamMembers,
        realMembers: true,
      );
      await tapKey(tester, 'team-settings-link');
      expect(find.text('Save changes'), findsOneWidget);
    });

    testWidgets('a Manager has no link to it on Team and roles', (
      tester,
    ) async {
      await pumpTeamScreen(
        tester,
        who: (u) => u.amina,
        team: (t) => t.cafeAtlas,
        route: RouteNames.teamMembers,
        realMembers: true,
      );
      expect(
        find.byKey(const ValueKey<String>('team-settings-link')),
        findsNothing,
      );
    });

    testWidgets('tap targets and labels', (tester) async {
      await _open(tester);
      final handle = tester.ensureSemantics();
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });

    for (final locale in <Locale>[const Locale('en'), const Locale('ar')]) {
      testWidgets(
        '${locale.languageCode}, 320x568 at text scale 2: no overflow',
        (tester) async {
          await _open(
            tester,
            locale: locale,
            size: const Size(320, 568),
            textScale: 2,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('Arabic copy', (tester) async {
      final ar = AppLocalizationsAr();
      await _open(tester, locale: const Locale('ar'));

      expect(find.text(ar.teams_settingsTitle), findsOneWidget);
      expect(find.text(ar.teams_settingsSave), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.text(ar.teams_settingsTitle))),
        TextDirection.rtl,
      );
    });
  });
}

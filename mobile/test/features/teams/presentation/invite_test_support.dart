import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/mock/fixtures/demo_teams.dart';
import 'package:tandem/core/mock/fixtures/demo_users.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/records/team_record.dart';
import 'package:tandem/core/mock/records/user_record.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/features/teams/data/team_repository.dart';

import 'teams_test_harness.dart';

/// Opens [route] for [team], as [who], with that team active.
///
/// With [open] false the team is only made active: the test goes to the route
/// itself (to set up a failure first).
Future<TeamsHarness> pumpTeamScreen(
  WidgetTester tester, {
  required UserRecord Function(DemoUsers users) who,
  required TeamRecord Function(DemoTeams teams) team,
  required String Function(String teamId) route,
  Locale? locale,
  Size size = const Size(390, 844),
  double textScale = 1,
  bool open = true,
  bool realMembers = false,
}) async {
  final h = await pumpTeams(
    tester,
    initialLocation: RouteNames.teamSwitcher,
    signInAs: who,
    locale: locale,
    size: size,
    textScale: textScale,
    realMembers: realMembers,
    realInvite: true,
  );
  final record = team(h.world.teams);
  final mine = await h.container
      .read(teamRepositoryProvider)
      .getTeam(userId: who(h.world.users).id, teamId: record.id);
  h.container.read(activeTeamProvider.notifier).select(mine);
  if (open) {
    h.router.go(route(record.id));
    await tester.pumpAndSettle();
  }
  return h;
}

/// Records what the app puts on the clipboard.
List<String> captureClipboard(WidgetTester tester) {
  final copied = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'Clipboard.setData') {
        copied.add(
          (call.arguments as Map<Object?, Object?>)['text']! as String,
        );
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return copied;
}

Future<void> tapKey(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey<String>(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Same as [MockControls.failNext] with a name that reads well in a test.
void failNextCall(MockControls controls) => controls.failNext();

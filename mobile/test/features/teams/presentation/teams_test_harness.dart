import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/mock/fixtures/demo_fixtures.dart';
import 'package:tandem/core/mock/fixtures/demo_users.dart';
import 'package:tandem/core/mock/mock_clock.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/mock_ids.dart';
import 'package:tandem/core/mock/mock_providers.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/core/mock/records/user_record.dart';
import 'package:tandem/core/network/current_user.dart';
import 'package:tandem/core/router/route_guard.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/router/router_refresh.dart';
import 'package:tandem/core/storage/app_settings.dart';
import 'package:tandem/core/storage/storage_providers.dart';
import 'package:tandem/core/theme/app_theme.dart';
import 'package:tandem/features/teams/presentation/screens/invite_members_screen.dart';
import 'package:tandem/features/teams/presentation/screens/joined_team_screen.dart';
import 'package:tandem/features/teams/presentation/screens/roles_info_screen.dart';
import 'package:tandem/features/teams/presentation/screens/team_and_roles_screen.dart';
import 'package:tandem/features/teams/presentation/screens/team_settings_screen.dart';
import 'package:tandem/features/teams/presentation/screens/team_setup_screen.dart';
import 'package:tandem/l10n/app_localizations.dart';

/// Everything a team screen test needs to look at after the pump.
class TeamsHarness {
  TeamsHarness({
    required this.container,
    required this.router,
    required this.store,
    required this.clock,
    required this.world,
    required this.controls,
  });

  final ProviderContainer container;
  final GoRouter router;
  final MockStore store;
  final ManualMockClock clock;
  final DemoWorld world;
  final MockControls controls;
}

CurrentUser currentUserOf(UserRecord user) => CurrentUser(
  id: user.id,
  email: user.email,
  fullName: user.fullName,
  language: user.language,
);

Widget _marker(String text) => Scaffold(body: Center(child: Text(text)));

/// A store filled with the demo world and a container wired to it, without a
/// widget tree. For controller tests.
({
  ProviderContainer container,
  MockStore store,
  DemoWorld world,
  MockControls controls,
})
makeTeamsContainer({
  UserRecord Function(DemoUsers users)? signInAs,
  MockControls? controls,
}) {
  final clock = ManualMockClock(DateTime.utc(2026, 11, 28, 12));
  final store = MockStore(clock: clock, ids: MockIdGenerator());
  final world = seedDemoFixtures(store);
  final usedControls = controls ?? MockControls.instant();
  final container = ProviderContainer(
    overrides: [
      mockStoreProvider.overrideWithValue(store),
      mockControlsProvider.overrideWithValue(usedControls),
    ],
  );
  addTearDown(container.dispose);
  if (signInAs != null) {
    container
        .read(authStateProvider.notifier)
        .signIn(currentUserOf(signInAs(world.users)));
  }
  return (
    container: container,
    store: store,
    world: world,
    controls: usedControls,
  );
}

/// Pumps a team screen inside a small router that uses the real guard.
///
/// Pages the team screens lead to are plain text markers: `home-page`,
/// `gate-page`, `sign-in-page`, `join-page`, `switcher-page`, `members-page`,
/// `invite-page`. Pass [screens] to put a real screen at a route instead. The
/// "You joined" screen and the roles information are real by default. Pass
/// [realMembers] to use the real Team and roles screen at the members route.
/// Team settings is real. Pass `realInvite: true` for the real Invite members
/// screen instead of the `invite-page` marker.
Future<TeamsHarness> pumpTeams(
  WidgetTester tester, {
  required String initialLocation,
  UserRecord Function(DemoUsers users)? signInAs,
  Locale? locale,
  Size size = const Size(390, 844),
  double textScale = 1,
  MockControls? controls,
  Map<String, WidgetBuilder> screens = const <String, WidgetBuilder>{},
  bool realMembers = false,
  bool realInvite = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final clock = ManualMockClock(DateTime.utc(2026, 11, 28, 12));
  final store = MockStore(clock: clock, ids: MockIdGenerator());
  final world = seedDemoFixtures(store);
  final usedControls = controls ?? MockControls.instant();

  final container = ProviderContainer(
    overrides: [
      mockStoreProvider.overrideWithValue(store),
      mockControlsProvider.overrideWithValue(usedControls),
      initialSettingsProvider.overrideWithValue(
        const AppSettings(reminderPromptSeen: true),
      ),
    ],
  );
  addTearDown(container.dispose);
  if (signInAs != null) {
    container
        .read(authStateProvider.notifier)
        .signIn(currentUserOf(signInAs(world.users)));
  }

  GoRoute route(String path, WidgetBuilder builder) =>
      GoRoute(path: path, builder: (context, _) => builder(context));

  final router = GoRouter(
    initialLocation: initialLocation,
    refreshListenable: container.read(routerRefreshProvider),
    redirect: (context, state) => redirectFor(
      auth: container.read(authStateProvider),
      team: container.read(activeTeamProvider),
      location: state.uri.toString(),
      reminderPromptSeen: container.read(settingsProvider).reminderPromptSeen,
    ),
    routes: <RouteBase>[
      route(
        RouteNames.teamSetup,
        screens[RouteNames.teamSetup] ?? (_) => const TeamSetupScreen(),
      ),
      route(
        RouteNames.joinTeam,
        screens[RouteNames.joinTeam] ?? (_) => _marker('join-page'),
      ),
      route(
        RouteNames.teamSwitcher,
        screens[RouteNames.teamSwitcher] ?? (_) => _marker('switcher-page'),
      ),
      GoRoute(
        path: RouteNames.joinedTeamPattern,
        builder: (context, state) =>
            JoinedTeamScreen(teamId: state.pathParameters['teamId']!),
      ),
      GoRoute(
        path: RouteNames.teamMembersPattern,
        builder: (context, state) => realMembers
            ? TeamAndRolesScreen(teamId: state.pathParameters['teamId']!)
            : _marker('members-page'),
      ),
      GoRoute(
        path: RouteNames.invitePattern,
        builder: (context, state) => realInvite
            ? InviteMembersScreen(teamId: state.pathParameters['teamId']!)
            : _marker('invite-page'),
      ),
      GoRoute(
        path: RouteNames.teamSettingsPattern,
        builder: (context, state) =>
            TeamSettingsScreen(teamId: state.pathParameters['teamId']!),
      ),
      route(
        RouteNames.rolesInfo,
        screens[RouteNames.rolesInfo] ?? (_) => const RolesInfoScreen(),
      ),
      route(RouteNames.home, (_) => _marker('home-page')),
      route(RouteNames.teamGate, (_) => _marker('gate-page')),
      route(RouteNames.signIn, (_) => _marker('sign-in-page')),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        routerConfig: router,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildAppTheme(locale?.languageCode ?? 'en'),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();

  return TeamsHarness(
    container: container,
    router: router,
    store: store,
    clock: clock,
    world: world,
    controls: usedControls,
  );
}

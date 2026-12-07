import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/app.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/di/app_dependencies.dart';
import 'package:tandem/core/di/app_providers.dart';
import 'package:tandem/core/mock/fixtures/demo_fixtures.dart';
import 'package:tandem/core/mock/fixtures/demo_users.dart';
import 'package:tandem/core/mock/mock_clock.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/mock_ids.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/core/mock/records/user_record.dart';
import 'package:tandem/core/network/current_user.dart';
import 'package:tandem/core/router/app_router.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/storage/app_settings.dart';
import 'package:tandem/core/storage/settings_cubit.dart';
import 'package:tandem/core/storage/settings_store.dart';
import 'package:tandem/features/teams/data/mock_team_repository.dart';
import 'package:tandem/features/teams/data/team_repository.dart';
import 'package:tandem/features/teams/presentation/screens/invite_members_screen.dart';
import 'package:tandem/features/teams/presentation/screens/roles_info_screen.dart';
import 'package:tandem/features/teams/presentation/screens/team_and_roles_screen.dart';
import 'package:tandem/features/teams/presentation/screens/team_setup_screen.dart';
import 'package:tandem/features/teams/presentation/state/my_teams_controller.dart';

/// Everything a team screen test needs to look at after the pump.
class TeamsHarness {
  TeamsHarness({
    required this.deps,
    required this.router,
    required this.store,
    required this.clock,
    required this.world,
    required this.controls,
    required this.authCubit,
    required this.activeTeamCubit,
  });

  final AppDependencies deps;
  final AppRouter router;
  final MockStore store;
  final ManualMockClock clock;
  final DemoWorld world;
  final MockControls controls;
  final AuthCubit authCubit;
  final ActiveTeamCubit activeTeamCubit;

  MyTeamsCubit get myTeamsCubit =>
      router.navigatorKey.currentContext!.read<MyTeamsCubit>();

  void goTo(String location) => router.navigatorKey.currentState!
      .pushNamedAndRemoveUntil<void>(location, (_) => false);

  Future<void> pushTo(String location) =>
      router.navigatorKey.currentState!.pushNamed<void>(location);
}

CurrentUser currentUserOf(UserRecord user) => CurrentUser(
  id: user.id,
  email: user.email,
  fullName: user.fullName,
  language: user.language,
);

Widget _marker(String text) => Scaffold(body: Center(child: Text(text)));

/// A store filled with the demo world and Cubits wired to it, without a
/// widget tree. For controller tests.
({
  AuthCubit authCubit,
  ActiveTeamCubit activeTeamCubit,
  MyTeamsCubit myTeamsCubit,
  TeamRepository repository,
  MockStore store,
  DemoWorld world,
  MockControls controls,
})
makeTeamsScope({
  UserRecord Function(DemoUsers users)? signInAs,
  MockControls? controls,
  TeamRepository? repository,
}) {
  final clock = ManualMockClock(DateTime.utc(2026, 11, 28, 12));
  final store = MockStore(clock: clock, ids: MockIdGenerator());
  final world = seedDemoFixtures(store);
  final usedControls = controls ?? MockControls.instant();
  final settingsCubit = SettingsCubit(store: InMemorySettingsStore());
  final authCubit = AuthCubit(settings: settingsCubit, store: store);
  if (signInAs != null) {
    authCubit.signIn(currentUserOf(signInAs(world.users)));
  }
  final activeTeamCubit = ActiveTeamCubit(authCubit: authCubit);
  final usedRepo =
      repository ?? MockTeamRepository(store: store, controls: usedControls);
  final myTeamsCubit = MyTeamsCubit(
    repository: usedRepo,
    authCubit: authCubit,
    activeTeamCubit: activeTeamCubit,
  );
  addTearDown(() async {
    await myTeamsCubit.close();
    await activeTeamCubit.close();
    await authCubit.close();
    await settingsCubit.close();
  });
  return (
    authCubit: authCubit,
    activeTeamCubit: activeTeamCubit,
    myTeamsCubit: myTeamsCubit,
    repository: usedRepo,
    store: store,
    world: world,
    controls: usedControls,
  );
}

/// Pumps a team screen inside [AppRouter] with the real guard.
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

  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  final clock = ManualMockClock(DateTime.utc(2026, 11, 28, 12));
  final store = MockStore(clock: clock, ids: MockIdGenerator());
  final world = seedDemoFixtures(store);
  final usedControls = controls ?? MockControls.instant();
  final initialSettings = AppSettings(
    reminderPromptSeen: true,
    followPhoneLanguage: locale == null,
    languageCode: locale?.languageCode ?? 'en',
  );
  final settingsCubit = SettingsCubit(
    store: InMemorySettingsStore(initialSettings),
    initial: initialSettings,
  );
  final authCubit = AuthCubit(settings: settingsCubit, store: store);
  if (signInAs != null) {
    authCubit.signIn(currentUserOf(signInAs(world.users)));
  }
  final activeTeamCubit = ActiveTeamCubit(authCubit: authCubit);

  final deps = AppDependencies(
    mockClock: clock,
    mockStore: store,
    mockControls: usedControls,
    initialSettings: initialSettings,
    settingsCubit: settingsCubit,
    authCubit: authCubit,
    activeTeamCubit: activeTeamCubit,
  );
  addTearDown(deps.dispose);

  final router = AppRouter(
    readAuth: () => authCubit.state,
    readTeam: () => activeTeamCubit.state,
    readReminderPromptSeen: () => settingsCubit.state.reminderPromptSeen,
    teamMembersBuilder: (_, teamId) => realMembers
        ? TeamAndRolesScreen(teamId: teamId)
        : _marker('members-page'),
    inviteBuilder: (_, teamId) => realInvite
        ? InviteMembersScreen(teamId: teamId)
        : _marker('invite-page'),
    overrides: <String, WidgetBuilder>{
      RouteNames.teamSetup:
          screens[RouteNames.teamSetup] ?? (_) => const TeamSetupScreen(),
      RouteNames.joinTeam:
          screens[RouteNames.joinTeam] ?? (_) => _marker('join-page'),
      RouteNames.teamSwitcher:
          screens[RouteNames.teamSwitcher] ?? (_) => _marker('switcher-page'),
      RouteNames.rolesInfo:
          screens[RouteNames.rolesInfo] ?? (_) => const RolesInfoScreen(),
      RouteNames.home: (_) => _marker('home-page'),
      RouteNames.teamGate: (_) => _marker('gate-page'),
      RouteNames.signIn: (_) => _marker('sign-in-page'),
    },
  );

  await tester.pumpWidget(
    AppProviders(
      dependencies: deps,
      child: TandemApp(router: router, initialRoute: initialLocation),
    ),
  );
  await tester.pumpAndSettle();

  return TeamsHarness(
    deps: deps,
    router: router,
    store: store,
    clock: clock,
    world: world,
    controls: usedControls,
    authCubit: authCubit,
    activeTeamCubit: activeTeamCubit,
  );
}

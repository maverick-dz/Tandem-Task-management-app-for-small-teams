import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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
import 'package:tandem/core/router/navigation.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/storage/app_settings.dart';
import 'package:tandem/core/storage/settings_cubit.dart';
import 'package:tandem/core/storage/settings_store.dart';
import 'package:tandem/core/theme/app_theme.dart';
import 'package:tandem/features/notifications/data/alerts_repository.dart';
import 'package:tandem/features/notifications/data/mock_alerts_repository.dart';
import 'package:tandem/features/notifications/presentation/screens/alerts_screen.dart';
import 'package:tandem/features/notifications/presentation/state/alerts_controller.dart';
import 'package:tandem/l10n/app_localizations.dart';

/// Local noon on the demo day. The alerts screen groups by local calendar
/// day, so the test clock is local too: "2 hours ago" is always today and
/// "1 day ago" is always earlier, in any time zone.
DateTime alertsTestNow() => DateTime(2026, 11, 28, 12);

CurrentUser alertsUserOf(UserRecord user) => CurrentUser(
  id: user.id,
  email: user.email,
  fullName: user.fullName,
  language: user.language,
);

/// Signs [user] in on [authCubit], replacing whoever was signed in.
void switchAccount(AuthCubit authCubit, UserRecord user) =>
    authCubit.signIn(alertsUserOf(user));

/// Everything an Alerts screen test needs to look at after the pump.
class AlertsHarness {
  AlertsHarness({
    required this.deps,
    required this.authCubit,
    required this.store,
    required this.clock,
    required this.world,
    required this.controls,
  });

  final AppDependencies deps;
  final AuthCubit authCubit;
  final MockStore store;
  final ManualMockClock clock;
  final DemoWorld world;
  final MockControls controls;

  void signInAs(UserRecord user) => switchAccount(authCubit, user);

  void signOut() => authCubit.signOut();
}

/// A store with the demo world and an [AlertsCubit] wired to it, without a
/// widget tree. For controller tests.
({
  AlertsCubit cubit,
  AuthCubit authCubit,
  MockStore store,
  DemoWorld world,
  MockControls controls,
})
makeAlertsScope({
  UserRecord Function(DemoUsers users)? signInAs,
  MockControls? controls,
  AlertsRepository? repository,
  void Function(MockStore store, DemoWorld world)? prepare,
}) {
  final clock = ManualMockClock(alertsTestNow());
  final store = MockStore(clock: clock, ids: MockIdGenerator());
  final world = seedDemoFixtures(store);
  prepare?.call(store, world);
  final usedControls = controls ?? MockControls.instant();
  final settingsCubit = SettingsCubit(store: InMemorySettingsStore());
  final authCubit = AuthCubit(settings: settingsCubit, store: store);
  if (signInAs != null) {
    authCubit.signIn(alertsUserOf(signInAs(world.users)));
  }
  final repo =
      repository ?? MockAlertsRepository(store: store, controls: usedControls);
  final cubit = AlertsCubit(repository: repo, authCubit: authCubit);
  addTearDown(() async {
    await cubit.close();
    await authCubit.close();
    await settingsCubit.close();
  });
  return (
    cubit: cubit,
    authCubit: authCubit,
    store: store,
    world: world,
    controls: usedControls,
  );
}

/// Pumps the real Alerts screen in a small router. Pages it can lead to are
/// text markers: `home-page` and `members-page:<teamId>`.
///
/// There is no route guard here: these tests are about the screen. The guard
/// has its own tests.
Future<AlertsHarness> pumpAlerts(
  WidgetTester tester, {
  UserRecord Function(DemoUsers users)? signInAs,
  Locale? locale,
  Size size = const Size(390, 844),
  double textScale = 1,
  MockControls? controls,
  bool settle = true,
  void Function(MockStore store, DemoWorld world)? prepare,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  final clock = ManualMockClock(alertsTestNow());
  final store = MockStore(clock: clock, ids: MockIdGenerator());
  final world = seedDemoFixtures(store);
  prepare?.call(store, world);
  final usedControls = controls ?? MockControls.instant();
  final initialSettings = AppSettings(
    followPhoneLanguage: locale == null,
    languageCode: locale?.languageCode ?? 'en',
  );
  final settingsCubit = SettingsCubit(
    store: InMemorySettingsStore(initialSettings),
    initial: initialSettings,
  );
  final authCubit = AuthCubit(settings: settingsCubit, store: store);
  final activeTeamCubit = ActiveTeamCubit(authCubit: authCubit);
  if (signInAs != null) {
    authCubit.signIn(alertsUserOf(signInAs(world.users)));
  }

  final deps = AppDependencies(
    mockClock: clock,
    mockStore: store,
    mockControls: usedControls,
    alertsNow: () => clock.now(),
    initialSettings: initialSettings,
    settingsCubit: settingsCubit,
    authCubit: authCubit,
    activeTeamCubit: activeTeamCubit,
  );
  addTearDown(deps.dispose);

  Widget marker(String text) => Scaffold(body: Center(child: Text(text)));

  await tester.pumpWidget(
    AppProviders(
      dependencies: deps,
      child: MaterialApp(
        initialRoute: RouteNames.alerts,
        onGenerateInitialRoutes: (initialRoute) {
          return <Route<dynamic>>[
            MaterialPageRoute<void>(
              settings: RouteSettings(name: initialRoute),
              builder: (_) => const AlertsScreen(),
            ),
          ];
        },
        onGenerateRoute: (settings) {
          final name = settings.name ?? RouteNames.alerts;
          final path = Uri.parse(name).path;
          if (path == RouteNames.home) {
            return MaterialPageRoute<void>(
              settings: settings,
              builder: (_) => marker('home-page'),
            );
          }
          final membersParams = matchPattern(
            path,
            RouteNames.teamMembersPattern,
          );
          if (membersParams != null) {
            return MaterialPageRoute<void>(
              settings: settings,
              builder: (_) => marker('members-page:${membersParams['teamId']}'),
            );
          }
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => const AlertsScreen(),
          );
        },
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildAppTheme(locale?.languageCode ?? 'en'),
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }

  return AlertsHarness(
    deps: deps,
    authCubit: authCubit,
    store: store,
    clock: clock,
    world: world,
    controls: usedControls,
  );
}

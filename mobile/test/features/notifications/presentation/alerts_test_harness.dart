import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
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
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/theme/app_theme.dart';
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

/// Signs [user] in on [container], replacing whoever was signed in.
void switchAccount(ProviderContainer container, UserRecord user) =>
    container.read(authStateProvider.notifier).signIn(alertsUserOf(user));

/// Everything an Alerts test needs to look at after the pump.
class AlertsHarness {
  AlertsHarness({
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

  void signInAs(UserRecord user) => switchAccount(container, user);

  void signOut() => container.read(authStateProvider.notifier).signOut();
}

/// A store with the demo world and a container wired to it, without a widget
/// tree. For controller tests.
({
  ProviderContainer container,
  MockStore store,
  DemoWorld world,
  MockControls controls,
})
makeAlertsContainer({
  UserRecord Function(DemoUsers users)? signInAs,
  MockControls? controls,
  List<Override> overrides = const <Override>[],
}) {
  final clock = ManualMockClock(alertsTestNow());
  final store = MockStore(clock: clock, ids: MockIdGenerator());
  final world = seedDemoFixtures(store);
  final usedControls = controls ?? MockControls.instant();
  final container = ProviderContainer(
    overrides: <Override>[
      mockStoreProvider.overrideWithValue(store),
      mockControlsProvider.overrideWithValue(usedControls),
      alertsNowProvider.overrideWithValue(() => clock.now()),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  if (signInAs != null) {
    container
        .read(authStateProvider.notifier)
        .signIn(alertsUserOf(signInAs(world.users)));
  }
  return (
    container: container,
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

  final clock = ManualMockClock(alertsTestNow());
  final store = MockStore(clock: clock, ids: MockIdGenerator());
  final world = seedDemoFixtures(store);
  prepare?.call(store, world);
  final usedControls = controls ?? MockControls.instant();

  final container = ProviderContainer(
    overrides: <Override>[
      mockStoreProvider.overrideWithValue(store),
      mockControlsProvider.overrideWithValue(usedControls),
      alertsNowProvider.overrideWithValue(() => clock.now()),
    ],
  );
  addTearDown(container.dispose);
  if (signInAs != null) {
    container
        .read(authStateProvider.notifier)
        .signIn(alertsUserOf(signInAs(world.users)));
  }

  Widget marker(String text) => Scaffold(body: Center(child: Text(text)));

  final router = GoRouter(
    initialLocation: RouteNames.alerts,
    routes: <RouteBase>[
      GoRoute(path: RouteNames.alerts, builder: (_, _) => const AlertsScreen()),
      GoRoute(path: RouteNames.home, builder: (_, _) => marker('home-page')),
      GoRoute(
        path: RouteNames.teamMembersPattern,
        builder: (_, state) =>
            marker('members-page:${state.pathParameters['teamId']}'),
      ),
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
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }

  return AlertsHarness(
    container: container,
    router: router,
    store: store,
    clock: clock,
    world: world,
    controls: usedControls,
  );
}
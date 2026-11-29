import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/mock/fixtures/demo_fixtures.dart';
import 'package:tandem/core/mock/mock_clock.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/mock_ids.dart';
import 'package:tandem/core/mock/mock_providers.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/core/router/route_guard.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/router/router_refresh.dart';
import 'package:tandem/core/storage/app_settings.dart';
import 'package:tandem/core/storage/storage_providers.dart';
import 'package:tandem/core/theme/app_theme.dart';
import 'package:tandem/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:tandem/features/auth/presentation/screens/sign_up_screen.dart';
import 'package:tandem/l10n/app_localizations.dart';

/// Pumps an auth screen inside a small router that uses the real guard, so a
/// test sees where the person ends up after signing in.
///
/// Pages the auth screens lead to are plain text markers: `reminders-page`,
/// `home-page`, `gate-page`, `policy-page`, `reset-page`, `check-page`,
/// `new-password-page`.
class AuthHarness {
  AuthHarness({
    required this.container,
    required this.router,
    required this.store,
    required this.clock,
  });

  final ProviderContainer container;
  final GoRouter router;
  final MockStore store;
  final ManualMockClock clock;
}

Widget _marker(String text) => Scaffold(body: Center(child: Text(text)));

Future<AuthHarness> pumpAuth(
  WidgetTester tester, {
  required String initialLocation,
  bool reminderPromptSeen = false,
  bool privacyConsent = false,
  Locale? locale,
  Size size = const Size(390, 844),
  double textScale = 1,
  MockControls? controls,
  Map<String, WidgetBuilder> screens = const <String, WidgetBuilder>{},
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final clock = ManualMockClock(DateTime.utc(2026, 11, 28, 12));
  final store = MockStore(clock: clock, ids: MockIdGenerator());
  seedDemoFixtures(store);

  final container = ProviderContainer(
    overrides: [
      mockStoreProvider.overrideWithValue(store),
      mockControlsProvider.overrideWithValue(
        controls ?? MockControls.instant(),
      ),
      initialSettingsProvider.overrideWithValue(
        AppSettings(
          privacyConsent: privacyConsent,
          reminderPromptSeen: reminderPromptSeen,
        ),
      ),
    ],
  );
  addTearDown(container.dispose);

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
        RouteNames.signIn,
        screens[RouteNames.signIn] ?? (_) => const SignInScreen(),
      ),
      route(
        RouteNames.signUp,
        screens[RouteNames.signUp] ?? (_) => const SignUpScreen(),
      ),
      route(
        RouteNames.resetPassword,
        screens[RouteNames.resetPassword] ?? (_) => _marker('reset-page'),
      ),
      route(
        RouteNames.checkEmail,
        screens[RouteNames.checkEmail] ?? (_) => _marker('check-page'),
      ),
      route(
        RouteNames.newPassword,
        screens[RouteNames.newPassword] ?? (_) => _marker('new-password-page'),
      ),
      route(RouteNames.privacyPolicy, (_) => _marker('policy-page')),
      route(RouteNames.allowReminders, (_) => _marker('reminders-page')),
      route(RouteNames.home, (_) => _marker('home-page')),
      route(RouteNames.teamGate, (_) => _marker('gate-page')),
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

  return AuthHarness(
    container: container,
    router: router,
    store: store,
    clock: clock,
  );
}

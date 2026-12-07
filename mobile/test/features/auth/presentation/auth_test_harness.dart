import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/app.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/di/app_dependencies.dart';
import 'package:tandem/core/di/app_providers.dart';
import 'package:tandem/core/mock/fixtures/demo_fixtures.dart';
import 'package:tandem/core/mock/mock_clock.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/mock_ids.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/core/router/app_router.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/storage/app_settings.dart';
import 'package:tandem/core/storage/settings_cubit.dart';
import 'package:tandem/core/storage/settings_store.dart';
import 'package:tandem/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:tandem/features/auth/presentation/screens/sign_up_screen.dart';
import 'package:tandem/features/auth/presentation/state/password_reset_controller.dart';

/// Pumps an auth screen inside a small router that uses the real guard, so a
/// test sees where the person ends up after signing in.
///
/// Pages the auth screens lead to are plain text markers: `reminders-page`,
/// `home-page`, `gate-page`, `policy-page`, `reset-page`, `check-page`,
/// `new-password-page`.
class AuthHarness {
  AuthHarness({
    required this.deps,
    required this.router,
    required this.store,
    required this.clock,
    required this.settingsCubit,
    required this.authCubit,
  });

  final AppDependencies deps;
  final AppRouter router;
  final MockStore store;
  final ManualMockClock clock;
  final SettingsCubit settingsCubit;
  final AuthCubit authCubit;

  PasswordResetCubit get passwordResetCubit =>
      router.navigatorKey.currentContext!.read<PasswordResetCubit>();

  void goTo(String location) => router.navigatorKey.currentState!
      .pushNamedAndRemoveUntil<void>(location, (_) => false);

  void pop() => router.navigatorKey.currentState!.pop();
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

  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  final clock = ManualMockClock(DateTime.utc(2026, 11, 28, 12));
  final store = MockStore(clock: clock, ids: MockIdGenerator());
  seedDemoFixtures(store);

  final initialSettings = AppSettings(
    privacyConsent: privacyConsent,
    reminderPromptSeen: reminderPromptSeen,
    followPhoneLanguage: locale == null,
    languageCode: locale?.languageCode ?? 'en',
  );
  final settingsCubit = SettingsCubit(
    store: InMemorySettingsStore(initialSettings),
    initial: initialSettings,
  );
  final authCubit = AuthCubit(settings: settingsCubit, store: store);
  final activeTeamCubit = ActiveTeamCubit(authCubit: authCubit);

  final deps = AppDependencies(
    mockClock: clock,
    mockStore: store,
    mockControls: controls ?? MockControls.instant(),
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
    overrides: <String, WidgetBuilder>{
      RouteNames.signIn:
          screens[RouteNames.signIn] ?? (_) => const SignInScreen(),
      RouteNames.signUp:
          screens[RouteNames.signUp] ?? (_) => const SignUpScreen(),
      RouteNames.resetPassword:
          screens[RouteNames.resetPassword] ?? (_) => _marker('reset-page'),
      RouteNames.checkEmail:
          screens[RouteNames.checkEmail] ?? (_) => _marker('check-page'),
      RouteNames.newPassword:
          screens[RouteNames.newPassword] ??
          (_) => _marker('new-password-page'),
      RouteNames.privacyPolicy: (_) => _marker('policy-page'),
      RouteNames.allowReminders: (_) => _marker('reminders-page'),
      RouteNames.home: (_) => _marker('home-page'),
      RouteNames.teamGate: (_) => _marker('gate-page'),
    },
  );

  await tester.pumpWidget(
    AppProviders(
      dependencies: deps,
      child: TandemApp(router: router, initialRoute: initialLocation),
    ),
  );
  await tester.pumpAndSettle();

  return AuthHarness(
    deps: deps,
    router: router,
    store: store,
    clock: clock,
    settingsCubit: settingsCubit,
    authCubit: authCubit,
  );
}

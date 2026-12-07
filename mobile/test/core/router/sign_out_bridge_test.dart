import 'package:flutter/material.dart';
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
import 'package:tandem/core/network/api_client.dart';
import 'package:tandem/core/network/current_user.dart';
import 'package:tandem/core/network/session.dart';
import 'package:tandem/core/network/unauthorized_signal.dart';
import 'package:tandem/core/notifications/push_gateway.dart';
import 'package:tandem/core/notifications/push_registration.dart';
import 'package:tandem/core/router/app_router.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/storage/app_settings.dart';
import 'package:tandem/core/storage/settings_cubit.dart';
import 'package:tandem/core/storage/settings_store.dart';
import 'package:tandem/core/storage/token_storage.dart';
import 'package:tandem/features/auth/data/models/reset_status.dart';

const _email = 'amina@tandem.example';

const _amina = CurrentUser(
  id: 'u1',
  email: _email,
  fullName: 'Amina',
  language: 'en',
);

class _FakeSessionCubit extends SessionCubit {
  _FakeSessionCubit({
    required super.tokenStorage,
    required super.pushRegistration,
  });

  @override
  Future<void> signOut() async {
    emit(const SessionState(restored: true, signedIn: false));
  }

  void markSignedIn() {
    emit(const SessionState(restored: true, signedIn: true));
  }
}

void main() {
  late AppDependencies deps;
  late SettingsCubit settingsCubit;
  late _FakeSessionCubit sessionCubit;
  late AuthCubit authCubit;
  late ActiveTeamCubit activeTeamCubit;
  late AppRouter router;

  Future<void> pumpBridge(WidgetTester tester) async {
    final store = MockStore(
      clock: ManualMockClock(DateTime.utc(2026, 11, 28, 12)),
      ids: MockIdGenerator(),
    );
    seedDemoFixtures(store);

    final tokenStorage = InMemoryTokenStorage();
    settingsCubit = SettingsCubit(
      store: InMemorySettingsStore(const AppSettings(reminderPromptSeen: true)),
      initial: const AppSettings(reminderPromptSeen: true),
    );
    authCubit = AuthCubit(settings: settingsCubit, store: store);
    activeTeamCubit = ActiveTeamCubit(authCubit: authCubit);

    final unauthorizedSignal = UnauthorizedSignal();
    final dio = buildAppDio(
      tokenStorage: tokenStorage,
      unauthorizedSignal: unauthorizedSignal,
    );
    sessionCubit = _FakeSessionCubit(
      tokenStorage: tokenStorage,
      pushRegistration: PushRegistration(
        dio: dio,
        gateway: const NoopPushGateway(),
        platform: 'android',
      ),
    );
    deps = AppDependencies(
      mockStore: store,
      mockControls: MockControls.instant(),
      tokenStorage: tokenStorage,
      unauthorizedSignal: unauthorizedSignal,
      dio: dio,
      initialSettings: const AppSettings(reminderPromptSeen: true),
      settingsCubit: settingsCubit,
      sessionCubit: sessionCubit,
      authCubit: authCubit,
      activeTeamCubit: activeTeamCubit,
    );

    addTearDown(deps.dispose);

    router = AppRouter(
      readAuth: () => authCubit.state,
      readTeam: () => activeTeamCubit.state,
      readReminderPromptSeen: () => settingsCubit.state.reminderPromptSeen,
      overrides: <String, WidgetBuilder>{
        RouteNames.signIn: (_) => const Scaffold(body: Text('sign-in')),
        RouteNames.teamGate: (_) => const Scaffold(body: Text('gate')),
      },
    );

    await tester.pumpWidget(
      AppProviders(
        dependencies: deps,
        child: TandemApp(router: router, initialRoute: RouteNames.signIn),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('M\'s sign-out clears R\'s signed-in person', (tester) async {
    await pumpBridge(tester);
    authCubit.signIn(_amina);
    await tester.pumpAndSettle();
    expect(authCubit.state.isSignedIn, isTrue);

    await sessionCubit.signOut();
    await tester.pumpAndSettle();

    expect(authCubit.state.isSignedIn, isFalse);
    expect(authCubit.state.user, isNull);
    expect(router.observer.currentLocation, RouteNames.signIn);
  });

  testWidgets('it also forgets a pending simulated reset', (tester) async {
    await pumpBridge(tester);
    await deps.authRepository.requestPasswordReset(_email);
    expect(await deps.authRepository.resetStatus(), ResetStatus.pending);
    authCubit.signIn(_amina);
    await tester.pumpAndSettle();

    await sessionCubit.signOut();
    await tester.pumpAndSettle();

    expect(await deps.authRepository.resetStatus(), ResetStatus.none);
  });

  testWidgets('a session that is signed in leaves R\'s state alone', (
    tester,
  ) async {
    await pumpBridge(tester);
    authCubit.signIn(_amina);
    await tester.pumpAndSettle();

    sessionCubit.markSignedIn();
    await tester.pumpAndSettle();

    expect(authCubit.state.isSignedIn, isTrue);
  });

  testWidgets('a session change while nobody is signed in stays on sign-in', (
    tester,
  ) async {
    await pumpBridge(tester);

    await sessionCubit.signOut();
    await tester.pumpAndSettle();

    expect(authCubit.state.isSignedIn, isFalse);
    expect(router.observer.currentLocation, RouteNames.signIn);
  });
}

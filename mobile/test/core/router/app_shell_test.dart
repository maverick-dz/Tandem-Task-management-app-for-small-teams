import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/app.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/di/app_dependencies.dart';
import 'package:tandem/core/di/app_providers.dart';
import 'package:tandem/core/domain/models/team_with_role_model.dart';
import 'package:tandem/core/mock/fixtures/demo_fixtures.dart';
import 'package:tandem/core/mock/mock_clock.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/mock_ids.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/core/network/current_user.dart';
import 'package:tandem/core/router/app_router.dart';
import 'package:tandem/core/router/app_shell.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/storage/app_settings.dart';
import 'package:tandem/core/storage/settings_cubit.dart';
import 'package:tandem/core/storage/settings_store.dart';
import 'package:tandem/core/widgets/app_bottom_nav.dart';
import 'package:tandem/features/teams/presentation/screens/team_and_roles_screen.dart';
import 'package:tandem/features/teams/presentation/widgets/teams_page.dart';

Widget _marker(String text) => Scaffold(body: Center(child: Text(text)));

class _Shell {
  _Shell(this.authCubit, this.activeTeamCubit, this.world, this.teams);

  final AuthCubit authCubit;
  final ActiveTeamCubit activeTeamCubit;
  final DemoWorld world;
  final List<TeamWithRole> teams;
}

/// The real tab shell, the real guard and the real Team tab, in [AppRouter].
Future<_Shell> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final clock = ManualMockClock(DateTime.utc(2026, 11, 28, 12));
  final store = MockStore(clock: clock, ids: MockIdGenerator());
  final world = seedDemoFixtures(store);

  final settingsCubit = SettingsCubit(
    store: InMemorySettingsStore(const AppSettings(reminderPromptSeen: true)),
    initial: const AppSettings(reminderPromptSeen: true),
  );
  final authCubit = AuthCubit(settings: settingsCubit, store: store);
  final activeTeamCubit = ActiveTeamCubit(authCubit: authCubit);

  final deps = AppDependencies(
    mockClock: clock,
    mockStore: store,
    mockControls: MockControls.instant(),
    initialSettings: const AppSettings(reminderPromptSeen: true),
    settingsCubit: settingsCubit,
    authCubit: authCubit,
    activeTeamCubit: activeTeamCubit,
  );
  addTearDown(deps.dispose);

  final amina = world.users.amina;
  authCubit.signIn(
    CurrentUser(
      id: amina.id,
      email: amina.email,
      fullName: amina.fullName,
      language: amina.language,
    ),
  );
  final teams = await deps.teamRepository.listMyTeams(userId: amina.id);
  activeTeamCubit.resolve(teams);

  final router = AppRouter(
    readAuth: () => authCubit.state,
    readTeam: () => activeTeamCubit.state,
    readReminderPromptSeen: () => settingsCubit.state.reminderPromptSeen,
    homeBuilder: (_) => _marker('home-page'),
    tasksBuilder: (_) => _marker('tasks-page'),
    progressBuilder: (_) => _marker('progress-page'),
    overrides: <String, WidgetBuilder>{
      RouteNames.teamGate: (_) => _marker('gate-page'),
      RouteNames.signIn: (_) => _marker('sign-in-page'),
    },
  );

  await tester.pumpWidget(
    AppProviders(
      dependencies: deps,
      child: TandemApp(router: router, initialRoute: RouteNames.home),
    ),
  );
  await tester.pumpAndSettle();
  return _Shell(authCubit, activeTeamCubit, world, teams);
}

int _selectedTab(WidgetTester tester) =>
    tester.widget<AppBottomNav>(find.byType(AppBottomNav)).currentIndex;

void main() {
  group('AppShell.indexOf', () {
    test('maps each tab path to its place in the bottom navigation', () {
      expect(AppShell.indexOf(RouteNames.home), 0);
      expect(AppShell.indexOf(RouteNames.tasks), 1);
      expect(AppShell.indexOf(RouteNames.progress), 2);
      expect(AppShell.indexOf(RouteNames.teamTab), 3);
    });

    test('ignores a query string and falls back to Home', () {
      expect(AppShell.indexOf('${RouteNames.tasks}?x=1'), 1);
      expect(AppShell.indexOf('/somewhere/else'), 0);
    });
  });

  group('tab shell', () {
    testWidgets('opens on Home with the bottom nav', (tester) async {
      await _pump(tester);

      expect(find.byType(AppBottomNav), findsOneWidget);
      expect(_selectedTab(tester), 0);
    });

    testWidgets('Tasks and Progress tabs switch the page and the pill', (
      tester,
    ) async {
      await _pump(tester);

      await tester.tap(find.text('Tasks'));
      await tester.pumpAndSettle();
      expect(find.text('tasks-page'), findsOneWidget);
      expect(_selectedTab(tester), 1);

      await tester.tap(find.text('Progress'));
      await tester.pumpAndSettle();
      expect(find.text('progress-page'), findsOneWidget);
      expect(_selectedTab(tester), 2);

      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(_selectedTab(tester), 0);
    });

    testWidgets('the Team tab shows Team and roles without a back button', (
      tester,
    ) async {
      final s = await _pump(tester);

      await tester.tap(find.text('Team'));
      await tester.pumpAndSettle();

      final hidden = tester.takeException();
      final pages = find.byType(TeamsPage, skipOffstage: false);
      final allTexts = <String>[
        for (final text in tester.widgetList<Text>(
          find.byType(Text, skipOffstage: false),
        ))
          if (text.data != null) text.data!,
      ];
      final diag =
          'TeamsPage count=${pages.evaluate().length}'
          '${pages.evaluate().isEmpty ? '' : ' size=${tester.getSize(pages.first)}'}; '
          'scrollables=${find.byType(Scrollable, skipOffstage: false).evaluate().length}; '
          'all texts incl. offstage: $allTexts';

      expect(_selectedTab(tester), 3);
      expect(find.byType(TeamAndRolesScreen), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);
      final shown = <String>[
        for (final text in tester.widgetList<Text>(find.byType(Text)))
          if (text.data != null) text.data!,
      ];
      expect(
        find.byKey(ValueKey<String>('member-row-${s.world.users.amina.id}')),
        findsOneWidget,
        reason:
            'first team: ${s.teams.first.name}; texts on screen: $shown; '
            'hidden exception: $hidden; $diag',
      );
    });

    testWidgets('the Team tab follows the active team', (tester) async {
      final s = await _pump(tester);
      await tester.tap(find.text('Team'));
      await tester.pumpAndSettle();

      TeamAndRolesScreen screen() =>
          tester.widget<TeamAndRolesScreen>(find.byType(TeamAndRolesScreen));
      expect(screen().teamId, s.teams.first.id);

      s.activeTeamCubit.select(s.teams[1]);
      await tester.pumpAndSettle();

      expect(screen().teamId, s.teams[1].id);
      expect(screen().isTab, isTrue);
    });

    testWidgets('signing out leaves the tabs', (tester) async {
      final s = await _pump(tester);

      s.authCubit.signOut();
      await tester.pumpAndSettle();

      expect(find.text('sign-in-page'), findsOneWidget);
      expect(find.byType(AppBottomNav), findsNothing);
    });
  });
}

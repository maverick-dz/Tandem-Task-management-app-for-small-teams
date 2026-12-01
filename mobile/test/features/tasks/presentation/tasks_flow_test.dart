import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/enums/task_status.dart';
import 'package:tandem/core/domain/models/team_with_role_model.dart';
import 'package:tandem/core/mock/fixtures/demo_fixtures.dart';
import 'package:tandem/core/mock/fixtures/demo_users.dart';
import 'package:tandem/core/mock/mock_clock.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/mock_ids.dart';
import 'package:tandem/core/mock/mock_providers.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/core/mock/records/user_record.dart';
import 'package:tandem/core/network/connectivity.dart';
import 'package:tandem/core/network/current_user.dart';
import 'package:tandem/core/router/app_shell.dart';
import 'package:tandem/core/router/route_guard.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/router/router_refresh.dart';
import 'package:tandem/core/storage/app_settings.dart';
import 'package:tandem/core/storage/settings_store.dart';
import 'package:tandem/core/storage/storage_providers.dart';
import 'package:tandem/core/theme/app_theme.dart';
import 'package:tandem/core/widgets/app_bottom_nav.dart';
import 'package:tandem/features/auth/presentation/state/sign_in_controller.dart';
import 'package:tandem/features/dashboard/presentation/screens/team_dashboard_screen.dart';
import 'package:tandem/features/onboarding/presentation/state/splash_decision.dart';
import 'package:tandem/features/progress/presentation/screens/progress_screen.dart';
import 'package:tandem/features/settings/presentation/screens/profile_settings_screen.dart';
import 'package:tandem/features/tasks/presentation/screens/task_detail_screen.dart';
import 'package:tandem/features/tasks/presentation/screens/task_form_screen.dart';
import 'package:tandem/features/tasks/presentation/screens/tasks_screen.dart';
import 'package:tandem/features/teams/data/team_repository.dart';
import 'package:tandem/l10n/app_localizations.dart';

class _Harness {
  _Harness({
    required this.container,
    required this.router,
    required this.store,
    required this.world,
    required this.controls,
  });

  final ProviderContainer container;
  final GoRouter router;
  final MockStore store;
  final DemoWorld world;
  final MockControls controls;
}

Future<_Harness> _pumpApp(
  WidgetTester tester, {
  String initialLocation = RouteNames.home,
  UserRecord Function(DemoUsers u)? signInAs,
  TeamWithRole Function(List<TeamWithRole> teams)? selectTeam,
  Locale locale = const Locale('en'),
  Size size = const Size(390, 844),
  double textScale = 1.0,
  bool online = true,
  MockControls? controls,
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
      settingsStoreProvider.overrideWithValue(InMemorySettingsStore()),
      initialSettingsProvider.overrideWithValue(
        AppSettings(
          reminderPromptSeen: true,
          followPhoneLanguage: false,
          languageCode: locale.languageCode,
        ),
      ),
      isOnlineProvider.overrideWith((_) => Stream<bool>.value(online)),
    ],
  );
  addTearDown(container.dispose);

  final user = (signInAs ?? (u) => u.amina)(world.users);
  container
      .read(authStateProvider.notifier)
      .signIn(
        CurrentUser(
          id: user.id,
          email: user.email,
          fullName: user.fullName,
          language: user.language,
        ),
      );
  final teams = await container
      .read(teamRepositoryProvider)
      .listMyTeams(userId: user.id);
  if (selectTeam != null && teams.isNotEmpty) {
    container.read(activeTeamProvider.notifier).select(selectTeam(teams));
  } else {
    container.read(activeTeamProvider.notifier).resolve(teams);
  }

  final router = GoRouter(
    initialLocation: initialLocation,
    refreshListenable: container.read(routerRefreshProvider),
    redirect: (context, state) => redirectFor(
      auth: container.read(authStateProvider),
      team: container.read(activeTeamProvider),
      location: state.uri.toString(),
      reminderPromptSeen: true,
    ),
    routes: <RouteBase>[
      GoRoute(
        path: RouteNames.profileSettings,
        builder: (_, _) => const ProfileSettingsScreen(),
      ),
      GoRoute(
        path: RouteNames.newTask,
        builder: (_, _) => const TaskFormScreen(),
      ),
      GoRoute(
        path: RouteNames.taskDetailPattern,
        builder: (_, state) =>
            TaskDetailScreen(taskId: state.pathParameters['taskId']!),
      ),
      GoRoute(
        path: RouteNames.taskEditPattern,
        builder: (_, state) =>
            TaskFormScreen(taskId: state.pathParameters['taskId']!),
      ),
      GoRoute(
        path: RouteNames.alerts,
        builder: (_, _) => const Scaffold(body: Center(child: Text('alerts'))),
      ),
      GoRoute(
        path: RouteNames.teamSwitcher,
        builder: (_, _) =>
            const Scaffold(body: Center(child: Text('switcher'))),
      ),
      GoRoute(
        path: RouteNames.invitePattern,
        builder: (_, _) => const Scaffold(body: Center(child: Text('invite'))),
      ),
      GoRoute(
        path: RouteNames.editProfile,
        builder: (_, _) =>
            const Scaffold(body: Center(child: Text('edit-profile'))),
      ),
      GoRoute(
        path: RouteNames.language,
        builder: (_, _) =>
            const Scaffold(body: Center(child: Text('language'))),
      ),
      GoRoute(
        path: RouteNames.feedback,
        builder: (_, _) =>
            const Scaffold(body: Center(child: Text('feedback'))),
      ),
      GoRoute(
        path: RouteNames.privacyPolicy,
        builder: (_, _) =>
            const Scaffold(body: Center(child: Text('privacy-policy'))),
      ),
      GoRoute(
        path: RouteNames.signIn,
        builder: (_, _) => const Scaffold(body: Center(child: Text('sign-in'))),
      ),
      buildTabShellRoute(
        home: (_) => const TeamDashboardScreen(),
        tasks: (context) {
          final uri = GoRouterState.of(context).uri;
          return TasksScreen(
            initialMemberId: uri.queryParameters['memberId'],
            showEveryone: uri.queryParameters['scope'] == 'everyone',
          );
        },
        progress: (_) => const ProgressScreen(),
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
        theme: buildAppTheme(locale.languageCode),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();

  return _Harness(
    container: container,
    router: router,
    store: store,
    world: world,
    controls: usedControls,
  );
}

void main() {
  group('Team dashboard (006 & 052)', () {
    testWidgets(
      'shows team progress, overdue/due tomorrow text labels and members',
      (tester) async {
        await _pumpApp(tester);

        expect(tester.getSize(find.byType(AppBottomNav)).height, lessThan(120));
        expect(find.text('Final-year project'), findsOneWidget);
        expect(find.text('12 of 20 tasks done'), findsOneWidget);
        expect(find.text('60%'), findsOneWidget);
        expect(find.text('8 still open'), findsOneWidget);
        expect(find.text('1 overdue'), findsOneWidget);
        expect(find.text('Due next'), findsOneWidget);
        expect(find.text('Amina, overdue'), findsOneWidget);
        expect(find.text('Sara, due tomorrow'), findsOneWidget);
        await tester.scrollUntilVisible(find.text('New task'), 200);
        expect(find.text('Who has what'), findsOneWidget);
        expect(find.text('New task'), findsOneWidget);
      },
    );

    testWidgets('new team with zero tasks shows setup checklist (052)', (
      tester,
    ) async {
      await _pumpApp(
        tester,
        signInAs: (u) => u.lina,
        selectTeam: (teams) =>
            teams.firstWhere((t) => t.name == 'Volunteers Oran'),
      );

      expect(find.text('Your team is ready'), findsOneWidget);
      expect(find.text('Create the team'), findsOneWidget);
      expect(find.text('Add three tasks'), findsOneWidget);
      expect(find.text('Invite your teammates'), findsNWidgets(2));
      expect(find.text('Nothing due yet'), findsOneWidget);
      expect(find.text('Add a task'), findsOneWidget);
    });
  });

  group('Tasks & Task detail & Store reactivity', () {
    testWidgets(
      'changing status on Task detail updates Dashboard and Progress at once',
      (tester) async {
        await _pumpApp(tester, initialLocation: RouteNames.tasks);

        expect(find.text('12 of 20'), findsOneWidget);
        await tester.tap(find.text('Draft survey questions'));
        await tester.pumpAndSettle();

        expect(find.text('Status'), findsOneWidget);
        expect(find.text('Reminder 1 day before'), findsOneWidget);
        expect(find.text('Comments'), findsNothing);
        expect(find.text('Checklist'), findsNothing);

        await tester.tap(find.text('Done').last);
        await tester.pumpAndSettle();

        expect(find.text('Draft survey questions is done'), findsOneWidget);
        await tester.tap(find.text('Back to tasks'));
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Home'));
        await tester.pumpAndSettle();
        expect(find.text('13 of 20 tasks done'), findsOneWidget);

        await tester.tap(find.text('Progress'));
        await tester.pumpAndSettle();
        expect(find.text('13'), findsOneWidget);
        expect(find.text('of 20 tasks done'), findsOneWidget);
      },
    );

    testWidgets(
      'Member view hides New task and shows lock banners (057, 058)',
      (tester) async {
        final h = await _pumpApp(
          tester,
          signInAs: (u) => u.nadir,
          initialLocation: RouteNames.tasks,
        );

        expect(
          find.text(
            'You can update your own tasks. Only Managers and Admins add or assign tasks.',
          ),
          findsOneWidget,
        );
        expect(find.text('New task'), findsNothing);

        final otherTask = h.store
            .tasksOfTeam(h.world.teams.neighbourhoodCleanup.id)
            .firstWhere((t) => t.assigneeId != h.world.users.nadir.id);
        h.router.go(RouteNames.taskDetail(otherTask.id));
        await tester.pumpAndSettle();

        expect(
          find.text('Only Amina can change the status of this task.'),
          findsOneWidget,
        );
        expect(find.text('Edit task'), findsNothing);
        expect(find.text('Delete task'), findsNothing);
      },
    );

    testWidgets('Offline state shows OfflineBanner on Tasks (029)', (
      tester,
    ) async {
      await _pumpApp(tester, initialLocation: RouteNames.tasks, online: false);

      expect(
        find.text(
          'No connection. You can read the tasks already loaded. Editing needs a connection.',
        ),
        findsOneWidget,
      );
    });

    testWidgets(
      'New task requires assignee (048), picks date (049), handles save failure (060), and deletes (025)',
      (tester) async {
        final h = await _pumpApp(tester, initialLocation: RouteNames.newTask);

        await tester.enterText(
          find.byType(TextField).first,
          'Prepare demo script',
        );
        await tester.tap(find.text('Create task'));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Choose who is responsible. A task cannot be saved without an assignee.',
          ),
          findsOneWidget,
        );

        await tester.tap(find.text('Sara'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Pick a date'));
        await tester.pumpAndSettle();
        expect(find.text('Choose a date'), findsOneWidget);
        await tester.tap(find.text('Set date'));
        await tester.pumpAndSettle();

        h.controls.failNext();
        await tester.tap(find.text('Create task'));
        await tester.pumpAndSettle();
        expect(find.text('Try again'), findsOneWidget);

        await tester.tap(find.text('Try again'));
        await tester.pumpAndSettle();

        expect(
          h.store
              .tasksOfTeam(h.world.teams.finalYearProject.id)
              .any((t) => t.title == 'Prepare demo script'),
          isTrue,
        );
      },
    );

    testWidgets('Delete task confirmation removes task (025)', (tester) async {
      final h = await _pumpApp(tester, initialLocation: RouteNames.tasks);
      final target = h.store
          .tasksOfTeam(h.world.teams.finalYearProject.id)
          .firstWhere(
            (t) =>
                t.status == TaskStatus.todo &&
                t.assigneeId == h.world.users.amina.id,
          );

      h.router.push(RouteNames.taskDetail(target.id));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete task'));
      await tester.pumpAndSettle();
      expect(find.text('Delete this task?'), findsOneWidget);
      expect(find.text('Keep task'), findsOneWidget);

      await tester.tap(find.text('Delete task').last);
      await tester.pumpAndSettle();

      expect(h.store.findTask(target.id), isNull);
    });
  });

  group('Progress & Profile settings', () {
    testWidgets('Progress filters by member into Tasks (011 -> 022)', (
      tester,
    ) async {
      await _pumpApp(tester, initialLocation: RouteNames.progress);

      expect(find.text('By person'), findsOneWidget);
      await tester.tap(find.text('Sara'));
      await tester.pumpAndSettle();

      expect(find.text('Tasks'), findsWidgets);
      expect(find.text('Book the presentation room'), findsOneWidget);
    });

    testWidgets(
      'Profile and settings toggles and chooses default reminder (015)',
      (tester) async {
        await _pumpApp(tester, initialLocation: RouteNames.profileSettings);

        expect(find.text('Profile and settings'), findsOneWidget);
        expect(find.text('Amina'), findsOneWidget);
        expect(find.text('amina@tandem.example'), findsOneWidget);

        await tester.tap(find.text('Default reminder'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('1 hour before'));
        await tester.pumpAndSettle();
        expect(find.text('1 hour before'), findsOneWidget);
      },
    );
  });

  group('RTL and small-viewport accessibility', () {
    for (final path in <String>[
      RouteNames.home,
      RouteNames.tasks,
      RouteNames.progress,
      RouteNames.newTask,
      RouteNames.profileSettings,
    ]) {
      testWidgets('Arabic RTL at 320x568 textScale 2.0 on $path: no overflow', (
        tester,
      ) async {
        await _pumpApp(
          tester,
          initialLocation: path,
          locale: const Locale('ar'),
          size: const Size(320, 568),
          textScale: 2.0,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('Sign-in persistence', () {
    test('persists signed-in user across container restarts and clears on sign-out', () async {
      final clock = ManualMockClock(DateTime.utc(2026, 11, 28, 12));
      final store1 = MockStore(clock: clock, ids: MockIdGenerator());
      seedDemoFixtures(store1);
      final settingsStore = InMemorySettingsStore(
        const AppSettings(
          onboardingSeen: true,
          privacyConsent: true,
          reminderPromptSeen: true,
        ),
      );

      final firstContainer = ProviderContainer(
        overrides: [
          mockStoreProvider.overrideWithValue(store1),
          mockControlsProvider.overrideWithValue(MockControls.instant()),
          settingsStoreProvider.overrideWithValue(settingsStore),
          initialSettingsProvider.overrideWithValue(settingsStore.settings),
        ],
      );
      addTearDown(firstContainer.dispose);

      final ok = await firstContainer
          .read(signInControllerProvider.notifier)
          .submit(email: 'amina@tandem.example', password: demoPassword);
      expect(ok, isTrue);
      expect(settingsStore.settings.signedInEmail, 'amina@tandem.example');

      final store2 = MockStore(clock: clock, ids: MockIdGenerator());
      final world2 = seedDemoFixtures(store2);
      final restored = await settingsStore.load();
      final restarted = ProviderContainer(
        overrides: [
          mockStoreProvider.overrideWithValue(store2),
          mockControlsProvider.overrideWithValue(MockControls.instant()),
          settingsStoreProvider.overrideWithValue(settingsStore),
          initialSettingsProvider.overrideWithValue(restored),
        ],
      );
      addTearDown(restarted.dispose);

      final auth = restarted.read(authStateProvider);
      expect(auth.isSignedIn, isTrue);
      expect(auth.user?.id, world2.users.amina.id);
      expect(
        nextRouteAfterSplash(
          settings: restarted.read(settingsProvider),
          signedIn: auth.isSignedIn,
        ),
        RouteNames.home,
      );

      restarted.read(authStateProvider.notifier).signOut();
      expect(restarted.read(authStateProvider).isSignedIn, isFalse);
      expect(settingsStore.settings.signedInEmail, isNull);
    });
  });
}

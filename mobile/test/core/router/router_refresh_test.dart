import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/app.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/di/app_dependencies.dart';
import 'package:tandem/core/di/app_providers.dart';
import 'package:tandem/core/domain/enums/team_purpose.dart';
import 'package:tandem/core/domain/models/team_model.dart';
import 'package:tandem/core/domain/models/team_with_role_model.dart';
import 'package:tandem/core/network/current_user.dart';
import 'package:tandem/core/permissions/role.dart';
import 'package:tandem/core/router/app_router.dart';
import 'package:tandem/core/router/navigation.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/storage/app_settings.dart';
import 'package:tandem/core/storage/settings_cubit.dart';
import 'package:tandem/core/storage/settings_store.dart';

const _user = CurrentUser(
  id: 'u1',
  email: 'amina@tandem.example',
  fullName: 'Amina',
  language: 'en',
);

final _team = TeamWithRole(
  team: Team(
    id: 't1',
    name: 'Team',
    purpose: TeamPurpose.other,
    createdAt: DateTime.utc(2026),
  ),
  role: Role.admin,
  memberCount: 1,
);

void main() {
  test('matchPattern parses parameters and rejects mismatches', () {
    expect(matchPattern('/tasks/42', RouteNames.taskDetailPattern), {
      'taskId': '42',
    });
    expect(matchPattern('/tasks/42?tab=1', RouteNames.taskDetailPattern), {
      'taskId': '42',
    });
    expect(matchPattern('/teams/t1/board', RouteNames.boardPattern), {
      'teamId': 't1',
    });
    expect(
      matchPattern('/tasks/42/edit', RouteNames.taskDetailPattern),
      isNull,
    );
    expect(matchPattern('/other/42', RouteNames.taskDetailPattern), isNull);
  });

  test('LocationObserver tracks only PageRoutes and preserves stack', () {
    final observer = LocationObserver();
    final page1 = MaterialPageRoute<void>(
      settings: const RouteSettings(name: '/home'),
      builder: (_) => const SizedBox.shrink(),
    );
    final dialog = _NonPageRoute();
    final page2 = MaterialPageRoute<void>(
      settings: const RouteSettings(name: '/alerts'),
      builder: (_) => const SizedBox.shrink(),
    );

    observer.didPush(page1, null);
    expect(observer.currentLocation, '/home');

    observer.didPush(dialog, page1);
    expect(observer.currentLocation, '/home');

    observer.didPop(dialog, page1);
    expect(observer.currentLocation, '/home');

    observer.didPush(page2, page1);
    expect(observer.currentLocation, '/alerts');

    observer.didPop(page2, page1);
    expect(observer.currentLocation, '/home');
  });

  test('AppRouter.redirect follows guard hops cleanly', () {
    var auth = const AuthState.signedOut();
    var team = const ActiveTeamState.unresolved();
    var promptSeen = false;

    final router = AppRouter(
      readAuth: () => auth,
      readTeam: () => team,
      readReminderPromptSeen: () => promptSeen,
    );

    expect(router.redirect(RouteNames.home), RouteNames.signIn);

    auth = const AuthState.signedIn(_user);
    expect(router.redirect(RouteNames.signIn), RouteNames.allowReminders);

    promptSeen = true;
    expect(router.redirect(RouteNames.signIn), RouteNames.teamGate);

    team = ActiveTeamState.selected(
      teamId: _team.id,
      role: _team.role,
      teamName: _team.name,
    );
    expect(router.redirect(RouteNames.signIn), RouteNames.home);
  });

  test('AppRouter.onGenerateRoute matches fixed /tasks/new before pattern', () {
    final router = AppRouter(
      readAuth: () => const AuthState.signedIn(_user),
      readTeam: () => ActiveTeamState.selected(
        teamId: _team.id,
        role: _team.role,
        teamName: _team.name,
      ),
      readReminderPromptSeen: () => true,
      overrides: <String, WidgetBuilder>{
        RouteNames.newTask: (_) => const Text('new-task-screen'),
      },
    );

    final route = router.onGenerateRoute(
      const RouteSettings(name: RouteNames.newTask),
    );
    expect(route.settings.name, RouteNames.newTask);
  });

  testWidgets(
    'router refreshes when the signed-in person or active team changes',
    (tester) async {
      final settingsCubit = SettingsCubit(
        store: InMemorySettingsStore(
          const AppSettings(reminderPromptSeen: true),
        ),
        initial: const AppSettings(reminderPromptSeen: true),
      );
      final authCubit = AuthCubit(settings: settingsCubit);
      final activeTeamCubit = ActiveTeamCubit(authCubit: authCubit);
      final deps = AppDependencies(
        initialSettings: const AppSettings(reminderPromptSeen: true),
        settingsCubit: settingsCubit,
        authCubit: authCubit,
        activeTeamCubit: activeTeamCubit,
      );
      addTearDown(deps.dispose);

      final router = AppRouter(
        readAuth: () => authCubit.state,
        readTeam: () => activeTeamCubit.state,
        readReminderPromptSeen: () => settingsCubit.state.reminderPromptSeen,
        homeBuilder: (_) => const Scaffold(body: Text('home')),
        overrides: <String, WidgetBuilder>{
          RouteNames.signIn: (_) => const Scaffold(body: Text('sign-in')),
          RouteNames.teamGate: (_) => const Scaffold(body: Text('gate')),
          RouteNames.teamSetup: (_) => const Scaffold(body: Text('setup')),
        },
      );

      await tester.pumpWidget(
        AppProviders(
          dependencies: deps,
          child: TandemApp(router: router, initialRoute: RouteNames.signIn),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('sign-in'), findsOneWidget);

      authCubit.signIn(_user);
      await tester.pumpAndSettle();
      expect(find.text('gate'), findsOneWidget);

      activeTeamCubit.select(_team);
      router.navigatorKey.currentState!.pushNamedAndRemoveUntil<void>(
        RouteNames.home,
        (_) => false,
      );
      await tester.pumpAndSettle();
      expect(find.text('home'), findsOneWidget);

      activeTeamCubit.resolve(const <TeamWithRole>[]);
      await tester.pumpAndSettle();
      expect(find.text('setup'), findsOneWidget);

      authCubit.signOut();
      await tester.pumpAndSettle();
      expect(find.text('sign-in'), findsOneWidget);
    },
  );
}

class _NonPageRoute extends PopupRoute<void> {
  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  String? get barrierLabel => null;

  @override
  Duration get transitionDuration => Duration.zero;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => const SizedBox.shrink();
}

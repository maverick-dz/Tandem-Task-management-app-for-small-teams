import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/enums/team_purpose.dart';
import 'package:tandem/core/domain/models/team_model.dart';
import 'package:tandem/core/domain/models/team_with_role_model.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/network/current_user.dart';
import 'package:tandem/core/permissions/role.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/features/teams/data/team_repository.dart';
import 'package:tandem/features/teams/presentation/screens/team_gate_screen.dart';
import 'package:tandem/l10n/app_localizations.dart';

const _amina = CurrentUser(
  id: 'u1',
  email: 'amina@tandem.example',
  fullName: 'Amina',
  language: 'en',
);

TeamWithRole _team(String id, Role role) => TeamWithRole(
  team: Team(
    id: id,
    name: 'Team $id',
    purpose: TeamPurpose.other,
    createdAt: DateTime.utc(2026),
  ),
  role: role,
  memberCount: 2,
);

/// Only `listMyTeams` works; any other call is a test mistake.
class _FakeTeams implements TeamRepository {
  _FakeTeams(this.onList);

  final Future<List<TeamWithRole>> Function() onList;

  @override
  Future<List<TeamWithRole>> listMyTeams({required String userId}) => onList();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late ProviderContainer container;

  Future<void> pumpGate(WidgetTester tester, TeamRepository repo) async {
    container = ProviderContainer(
      overrides: [teamRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    container.read(authStateProvider.notifier).signIn(_amina);

    final router = GoRouter(
      initialLocation: RouteNames.teamGate,
      routes: <RouteBase>[
        GoRoute(
          path: RouteNames.teamGate,
          builder: (_, _) => const TeamGateScreen(),
        ),
        GoRoute(
          path: RouteNames.home,
          builder: (_, _) => const Scaffold(body: Text('home-page')),
        ),
        GoRoute(
          path: RouteNames.teamSetup,
          builder: (_, _) => const Scaffold(body: Text('setup-page')),
        ),
      ],
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
  }

  testWidgets('shows loading, then opens home when there are teams', (
    tester,
  ) async {
    final completer = Completer<List<TeamWithRole>>();
    await pumpGate(tester, _FakeTeams(() => completer.future));
    await tester.pump();

    expect(find.text('Loading your teams'), findsOneWidget);
    expect(find.text('home-page'), findsNothing);

    completer.complete([_team('a', Role.admin), _team('b', Role.member)]);
    await tester.pumpAndSettle();

    expect(find.text('home-page'), findsOneWidget);
    final state = container.read(activeTeamProvider);
    expect(state.status, ActiveTeamStatus.selected);
    expect(state.teamId, 'a');
    expect(state.role, Role.admin);
  });

  testWidgets('opens team setup when the person has no team', (tester) async {
    await pumpGate(tester, _FakeTeams(() async => const <TeamWithRole>[]));
    await tester.pumpAndSettle();

    expect(find.text('setup-page'), findsOneWidget);
    expect(container.read(activeTeamProvider).status, ActiveTeamStatus.none);
  });

  testWidgets('shows an error with retry, and retry works', (tester) async {
    var calls = 0;
    await pumpGate(
      tester,
      _FakeTeams(() async {
        calls++;
        if (calls == 1) throw const ApiError.network();
        return [_team('a', Role.member)];
      }),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('No connection. Check your network and try again.'),
      findsOneWidget,
    );
    expect(find.text('home-page'), findsNothing);
    expect(
      container.read(activeTeamProvider).status,
      ActiveTeamStatus.unresolved,
    );

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('home-page'), findsOneWidget);
    expect(calls, 2);
  });

  testWidgets('an answer that arrives after sign-out is ignored', (
    tester,
  ) async {
    final completer = Completer<List<TeamWithRole>>();
    await pumpGate(tester, _FakeTeams(() => completer.future));
    await tester.pump();

    container.read(authStateProvider.notifier).signOut();
    completer.complete([_team('a', Role.admin)]);
    await tester.pumpAndSettle();

    expect(find.text('home-page'), findsNothing);
    expect(
      container.read(activeTeamProvider).status,
      ActiveTeamStatus.unresolved,
    );
  });
}

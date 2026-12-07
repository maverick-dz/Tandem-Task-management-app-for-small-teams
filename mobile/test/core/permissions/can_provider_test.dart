import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/app_context.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/di/app_dependencies.dart';
import 'package:tandem/core/di/app_providers.dart';
import 'package:tandem/core/domain/enums/team_purpose.dart';
import 'package:tandem/core/domain/models/team_model.dart';
import 'package:tandem/core/domain/models/team_with_role_model.dart';
import 'package:tandem/core/network/current_user.dart';
import 'package:tandem/core/permissions/permission.dart';
import 'package:tandem/core/permissions/role.dart';

const _amina = CurrentUser(
  id: 'u1',
  email: 'amina@tandem.example',
  fullName: 'Amina',
  language: 'en',
);

TeamWithRole _team(Role role) => TeamWithRole(
  team: Team(
    id: 't1',
    name: 'Team',
    purpose: TeamPurpose.other,
    createdAt: DateTime.utc(2026),
  ),
  role: role,
  memberCount: 2,
);

void main() {
  late BuildContext captured;

  Future<AppDependencies> pumpHarness(WidgetTester tester) async {
    final deps = AppDependencies();
    addTearDown(deps.dispose);
    await tester.pumpWidget(
      AppProviders(
        dependencies: deps,
        child: MaterialApp(
          home: Builder(
            builder: (context) {
              captured = context;
              // Subscribe so AppContext watchers are exercised.
              context.watchSignedInUser();
              context.watchIsOffline();
              for (final p in Permission.values) {
                context.watchCan(p);
              }
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
    captured.read<AuthCubit>().signIn(_amina);
    await tester.pump();
    return deps;
  }

  bool readCan(Permission p) => captured.readCan(p);

  testWidgets('nothing is allowed before a team is active', (tester) async {
    await pumpHarness(tester);
    for (final p in Permission.values) {
      expect(readCan(p), isFalse, reason: p.apiValue);
    }
  });

  testWidgets('nothing is allowed when the person has no team', (tester) async {
    await pumpHarness(tester);
    captured.read<ActiveTeamCubit>().resolve(const []);
    await tester.pump();
    for (final p in Permission.values) {
      expect(readCan(p), isFalse, reason: p.apiValue);
    }
  });

  testWidgets('a Member can view and change own status only', (tester) async {
    await pumpHarness(tester);
    captured.read<ActiveTeamCubit>().select(_team(Role.member));
    await tester.pump();
    expect(readCan(Permission.viewTeam), isTrue);
    expect(readCan(Permission.changeOwnTaskStatus), isTrue);
    expect(readCan(Permission.createTask), isFalse);
    expect(readCan(Permission.manageMembers), isFalse);
    expect(readCan(Permission.manageRoles), isFalse);
    expect(readCan(Permission.manageTeam), isFalse);
  });

  testWidgets('a Manager handles tasks but not members', (tester) async {
    await pumpHarness(tester);
    captured.read<ActiveTeamCubit>().select(_team(Role.manager));
    await tester.pump();
    expect(readCan(Permission.createTask), isTrue);
    expect(readCan(Permission.assignTask), isTrue);
    expect(readCan(Permission.editTask), isTrue);
    expect(readCan(Permission.deleteTask), isTrue);
    expect(readCan(Permission.manageMembers), isFalse);
  });

  testWidgets('an Admin can do everything', (tester) async {
    await pumpHarness(tester);
    captured.read<ActiveTeamCubit>().select(_team(Role.admin));
    await tester.pump();
    for (final p in Permission.values) {
      expect(readCan(p), isTrue, reason: p.apiValue);
    }
  });

  testWidgets('the answer follows a change of role', (tester) async {
    await pumpHarness(tester);
    final cubit = captured.read<ActiveTeamCubit>();
    cubit.select(_team(Role.admin));
    await tester.pump();
    expect(readCan(Permission.manageRoles), isTrue);

    cubit.resolve([_team(Role.member)]);
    await tester.pump();
    expect(readCan(Permission.manageRoles), isFalse);
  });

  testWidgets('signing out takes every permission away', (tester) async {
    await pumpHarness(tester);
    captured.read<ActiveTeamCubit>().select(_team(Role.admin));
    await tester.pump();
    captured.read<AuthCubit>().signOut();
    await tester.pump();
    expect(readCan(Permission.viewTeam), isFalse);
  });
}

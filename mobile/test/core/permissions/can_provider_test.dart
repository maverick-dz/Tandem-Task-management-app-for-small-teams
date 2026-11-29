import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/enums/team_purpose.dart';
import 'package:tandem/core/domain/models/team_model.dart';
import 'package:tandem/core/domain/models/team_with_role_model.dart';
import 'package:tandem/core/network/current_user.dart';
import 'package:tandem/core/permissions/can_provider.dart';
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
  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(authStateProvider.notifier).signIn(_amina);
  });

  bool can(Permission p) => container.read(canProvider(p));

  test('nothing is allowed before a team is active', () {
    for (final p in Permission.values) {
      expect(can(p), isFalse, reason: p.apiValue);
    }
  });

  test('nothing is allowed when the person has no team', () {
    container.read(activeTeamProvider.notifier).resolve(const []);
    for (final p in Permission.values) {
      expect(can(p), isFalse, reason: p.apiValue);
    }
  });

  test('a Member can view and change own status only', () {
    container.read(activeTeamProvider.notifier).select(_team(Role.member));
    expect(can(Permission.viewTeam), isTrue);
    expect(can(Permission.changeOwnTaskStatus), isTrue);
    expect(can(Permission.createTask), isFalse);
    expect(can(Permission.manageMembers), isFalse);
    expect(can(Permission.manageRoles), isFalse);
    expect(can(Permission.manageTeam), isFalse);
  });

  test('a Manager handles tasks but not members', () {
    container.read(activeTeamProvider.notifier).select(_team(Role.manager));
    expect(can(Permission.createTask), isTrue);
    expect(can(Permission.assignTask), isTrue);
    expect(can(Permission.editTask), isTrue);
    expect(can(Permission.deleteTask), isTrue);
    expect(can(Permission.manageMembers), isFalse);
  });

  test('an Admin can do everything', () {
    container.read(activeTeamProvider.notifier).select(_team(Role.admin));
    for (final p in Permission.values) {
      expect(can(p), isTrue, reason: p.apiValue);
    }
  });

  test('the answer follows a change of role', () {
    final notifier = container.read(activeTeamProvider.notifier);
    notifier.select(_team(Role.admin));
    expect(can(Permission.manageRoles), isTrue);

    notifier.resolve([_team(Role.member)]);
    expect(can(Permission.manageRoles), isFalse);
  });

  test('signing out takes every permission away', () {
    container.read(activeTeamProvider.notifier).select(_team(Role.admin));
    container.read(authStateProvider.notifier).signOut();
    expect(can(Permission.viewTeam), isFalse);
  });
}

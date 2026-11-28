import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/enums/team_purpose.dart';
import 'package:tandem/core/domain/models/team_model.dart';
import 'package:tandem/core/domain/models/team_with_role_model.dart';
import 'package:tandem/core/network/current_user.dart';
import 'package:tandem/core/permissions/role.dart';

const _amina = CurrentUser(
  id: 'u1',
  email: 'amina@tandem.example',
  fullName: 'Amina',
  language: 'en',
);

const _sara = CurrentUser(
  id: 'u2',
  email: 'sara@tandem.example',
  fullName: 'Sara',
  language: 'en',
);

TeamWithRole _team(String id, String name, Role role) => TeamWithRole(
  team: Team(
    id: id,
    name: name,
    purpose: TeamPurpose.other,
    createdAt: DateTime.utc(2026),
  ),
  role: role,
  memberCount: 3,
);

void main() {
  late ProviderContainer container;
  late ActiveTeamNotifier notifier;

  ActiveTeamState read() => container.read(activeTeamProvider);

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(authStateProvider.notifier).signIn(_amina);
    notifier = container.read(activeTeamProvider.notifier);
  });

  test('starts unresolved with nothing exposed', () {
    expect(read().status, ActiveTeamStatus.unresolved);
    expect(container.read(activeTeamIdProvider), isNull);
    expect(container.read(activeRoleProvider), isNull);
  });

  test('an empty list means no team', () {
    notifier.resolve(const <TeamWithRole>[]);
    expect(read().status, ActiveTeamStatus.none);
    expect(read().isSelected, isFalse);
    expect(container.read(activeTeamIdProvider), isNull);
  });

  test('resolve picks the earliest-joined team first', () {
    notifier.resolve([
      _team('a', 'First', Role.admin),
      _team('b', 'Second', Role.member),
    ]);
    expect(read().teamId, 'a');
    expect(read().role, Role.admin);
    expect(read().teamName, 'First');
    expect(container.read(activeTeamIdProvider), 'a');
    expect(container.read(activeRoleProvider), Role.admin);
  });

  test('an explicit choice survives a refresh', () {
    final teams = [
      _team('a', 'First', Role.admin),
      _team('b', 'Second', Role.member),
    ];
    notifier.resolve(teams);
    notifier.select(teams[1]);
    expect(read().teamId, 'b');

    notifier.resolve(teams);
    expect(read().teamId, 'b');
    expect(container.read(activeRoleProvider), Role.member);
  });

  test('a removed active team falls back to the earliest one', () {
    final teams = [
      _team('a', 'First', Role.admin),
      _team('b', 'Second', Role.member),
      _team('c', 'Third', Role.manager),
    ];
    notifier.select(teams[2]);
    notifier.resolve([teams[0], teams[1]]);
    expect(read().teamId, 'a');
  });

  test('losing the last team leads to none, and a new one is picked up', () {
    notifier.select(_team('a', 'First', Role.admin));
    notifier.resolve(const <TeamWithRole>[]);
    expect(read().status, ActiveTeamStatus.none);

    notifier.resolve([_team('z', 'New', Role.member)]);
    expect(read().teamId, 'z');
  });

  test('a refresh updates the role when it changed', () {
    notifier.resolve([_team('a', 'First', Role.admin)]);
    expect(container.read(activeRoleProvider), Role.admin);

    notifier.resolve([_team('a', 'First', Role.member)]);
    expect(container.read(activeRoleProvider), Role.member);
  });

  test('a refresh updates the team name', () {
    notifier.resolve([_team('a', 'Old', Role.admin)]);
    notifier.resolve([_team('a', 'Renamed', Role.admin)]);
    expect(read().teamName, 'Renamed');
  });

  test('signing out forgets the team', () {
    notifier.select(_team('a', 'First', Role.admin));
    container.read(authStateProvider.notifier).signOut();
    expect(read().status, ActiveTeamStatus.unresolved);
    expect(container.read(activeTeamIdProvider), isNull);
    expect(container.read(activeRoleProvider), isNull);
  });

  test('another account never sees the previous account team', () {
    container
        .read(activeTeamProvider.notifier)
        .select(_team('a', 'Aminas team', Role.admin));
    container.read(authStateProvider.notifier).signIn(_sara);

    expect(read().status, ActiveTeamStatus.unresolved);

    // The previous choice must not leak into the next account's fallback.
    container.read(activeTeamProvider.notifier).resolve([
      _team('x', 'Saras first', Role.member),
      _team('a', 'Aminas team', Role.admin),
    ]);
    expect(read().teamId, 'x');
  });

  test('equal states compare equal', () {
    expect(const ActiveTeamState.none(), const ActiveTeamState.none());
    expect(
      const ActiveTeamState.selected(
        teamId: 'a',
        role: Role.admin,
        teamName: 'T',
      ),
      const ActiveTeamState.selected(
        teamId: 'a',
        role: Role.admin,
        teamName: 'T',
      ),
    );
    expect(
      const ActiveTeamState.none() == const ActiveTeamState.unresolved(),
      isFalse,
    );
  });
}

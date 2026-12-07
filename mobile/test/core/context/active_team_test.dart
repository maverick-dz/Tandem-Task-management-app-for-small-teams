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
  late AuthCubit authCubit;
  late ActiveTeamCubit cubit;

  ActiveTeamState read() => cubit.state;

  setUp(() async {
    authCubit = AuthCubit();
    addTearDown(authCubit.close);
    authCubit.signIn(_amina);
    cubit = ActiveTeamCubit(authCubit: authCubit);
    addTearDown(cubit.close);
  });

  test('starts unresolved with nothing exposed', () {
    expect(read().status, ActiveTeamStatus.unresolved);
    expect(read().teamId, isNull);
    expect(read().role, isNull);
  });

  test('an empty list means no team', () {
    cubit.resolve(const <TeamWithRole>[]);
    expect(read().status, ActiveTeamStatus.none);
    expect(read().isSelected, isFalse);
    expect(read().teamId, isNull);
  });

  test('resolve picks the earliest-joined team first', () {
    cubit.resolve([
      _team('a', 'First', Role.admin),
      _team('b', 'Second', Role.member),
    ]);
    expect(read().teamId, 'a');
    expect(read().role, Role.admin);
    expect(read().teamName, 'First');
  });

  test('an explicit choice survives a refresh', () {
    final teams = [
      _team('a', 'First', Role.admin),
      _team('b', 'Second', Role.member),
    ];
    cubit.resolve(teams);
    cubit.select(teams[1]);
    expect(read().teamId, 'b');

    cubit.resolve(teams);
    expect(read().teamId, 'b');
    expect(read().role, Role.member);
  });

  test('a removed active team falls back to the earliest one', () {
    final teams = [
      _team('a', 'First', Role.admin),
      _team('b', 'Second', Role.member),
      _team('c', 'Third', Role.manager),
    ];
    cubit.select(teams[2]);
    cubit.resolve([teams[0], teams[1]]);
    expect(read().teamId, 'a');
  });

  test('losing the last team leads to none, and a new one is picked up', () {
    cubit.select(_team('a', 'First', Role.admin));
    cubit.resolve(const <TeamWithRole>[]);
    expect(read().status, ActiveTeamStatus.none);

    cubit.resolve([_team('z', 'New', Role.member)]);
    expect(read().teamId, 'z');
  });

  test('a refresh updates the role when it changed', () {
    cubit.resolve([_team('a', 'First', Role.admin)]);
    expect(read().role, Role.admin);

    cubit.resolve([_team('a', 'First', Role.member)]);
    expect(read().role, Role.member);
  });

  test('a refresh updates the team name', () {
    cubit.resolve([_team('a', 'Old', Role.admin)]);
    cubit.resolve([_team('a', 'Renamed', Role.admin)]);
    expect(read().teamName, 'Renamed');
  });

  test('signing out forgets the team', () async {
    cubit.select(_team('a', 'First', Role.admin));
    authCubit.signOut();
    await Future<void>.delayed(Duration.zero);
    expect(read().status, ActiveTeamStatus.unresolved);
    expect(read().teamId, isNull);
    expect(read().role, isNull);
  });

  test('another account never sees the previous account team', () async {
    cubit.select(_team('a', 'Aminas team', Role.admin));
    authCubit.signIn(_sara);
    await Future<void>.delayed(Duration.zero);

    expect(read().status, ActiveTeamStatus.unresolved);

    // The previous choice must not leak into the next account's fallback.
    cubit.resolve([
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

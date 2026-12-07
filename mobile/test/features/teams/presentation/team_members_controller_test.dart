import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/domain/models/team_member_view_model.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/permissions/role.dart';
import 'package:tandem/features/teams/presentation/state/team_members_controller.dart';

import 'teams_test_harness.dart';

Future<List<TeamMemberView>> _waitData(TeamMembersCubit cubit) async {
  if (!cubit.state.isLoading) {
    if (cubit.state.hasError) throw cubit.state.error!;
    if (cubit.state.hasValue) return cubit.state.value!;
  }
  final next = await cubit.stream.firstWhere((s) => !s.isLoading);
  if (next.hasError) throw next.error!;
  return next.value!;
}

Role? _roleOf(List<TeamMemberView>? list, String userId) =>
    list?.where((m) => m.userId == userId).firstOrNull?.role;

void main() {
  test('loads Admins first, then Managers, then Members by name', () async {
    final h = makeTeamsScope(signInAs: (u) => u.amina);
    final team = h.world.teams.finalYearProject;
    final cubit = TeamMembersCubit(
      teamId: team.id,
      repository: h.repository,
      authCubit: h.authCubit,
      myTeamsCubit: h.myTeamsCubit,
    );
    addTearDown(cubit.close);

    final members = await _waitData(cubit);

    expect(members.map((m) => m.fullName).toList(), <String>[
      'Amina',
      'Sara',
      'Karim',
      'Yacine',
    ]);
    expect(members.first.isCurrentUser, isTrue);
    expect(members.first.isLastAdmin, isTrue);
  });

  test('nobody signed in gets an empty list', () async {
    final h = makeTeamsScope();
    final cubit = TeamMembersCubit(
      teamId: h.world.teams.finalYearProject.id,
      repository: h.repository,
      authCubit: h.authCubit,
      myTeamsCubit: h.myTeamsCubit,
    );
    addTearDown(cubit.close);
    expect(await _waitData(cubit), isEmpty);
  });

  test('a stranger gets notFound', () async {
    final h = makeTeamsScope(signInAs: (u) => u.omar);
    final cubit = TeamMembersCubit(
      teamId: h.world.teams.finalYearProject.id,
      repository: h.repository,
      authCubit: h.authCubit,
      myTeamsCubit: h.myTeamsCubit,
    );
    addTearDown(cubit.close);
    await expectLater(
      _waitData(cubit),
      throwsA(
        isA<ApiError>().having((e) => e.kind, 'kind', ApiErrorKind.notFound),
      ),
    );
  });

  test('changeRole saves and loads the list again', () async {
    final h = makeTeamsScope(signInAs: (u) => u.amina);
    final team = h.world.teams.finalYearProject;
    final cubit = TeamMembersCubit(
      teamId: team.id,
      repository: h.repository,
      authCubit: h.authCubit,
      myTeamsCubit: h.myTeamsCubit,
    );
    addTearDown(cubit.close);
    await _waitData(cubit);

    await cubit.changeRole(
      memberId: h.world.users.yacine.id,
      role: Role.manager,
    );

    expect(_roleOf(cubit.state.value, h.world.users.yacine.id), Role.manager);
    expect(
      h.store.findMembership(team.id, h.world.users.yacine.id)!.role,
      Role.manager,
    );
  });

  test(
    'demoting the only Admin throws LAST_ADMIN and changes nothing',
    () async {
      final h = makeTeamsScope(signInAs: (u) => u.amina);
      final team = h.world.teams.finalYearProject;
      final cubit = TeamMembersCubit(
        teamId: team.id,
        repository: h.repository,
        authCubit: h.authCubit,
        myTeamsCubit: h.myTeamsCubit,
      );
      addTearDown(cubit.close);
      await _waitData(cubit);

      await expectLater(
        cubit.changeRole(memberId: h.world.users.amina.id, role: Role.member),
        throwsA(
          isA<ApiError>().having((e) => e.kind, 'kind', ApiErrorKind.lastAdmin),
        ),
      );

      expect(_roleOf(cubit.state.value, h.world.users.amina.id), Role.admin);
    },
  );

  test('a Manager may not change roles or remove people', () async {
    final h = makeTeamsScope(signInAs: (u) => u.amina);
    final team = h.world.teams.cafeAtlas; // Amina is a Manager here
    final cubit = TeamMembersCubit(
      teamId: team.id,
      repository: h.repository,
      authCubit: h.authCubit,
      myTeamsCubit: h.myTeamsCubit,
    );
    addTearDown(cubit.close);
    await _waitData(cubit);

    for (final action in <Future<void> Function()>[
      () => cubit.changeRole(
        memberId: h.world.users.karim.id,
        role: Role.manager,
      ),
      () => cubit.removeMember(memberId: h.world.users.karim.id),
    ]) {
      await expectLater(
        action(),
        throwsA(
          isA<ApiError>().having((e) => e.kind, 'kind', ApiErrorKind.forbidden),
        ),
      );
    }
  });

  test('removeMember removes only that membership', () async {
    final h = makeTeamsScope(signInAs: (u) => u.amina);
    final team = h.world.teams.finalYearProject;
    final cubit = TeamMembersCubit(
      teamId: team.id,
      repository: h.repository,
      authCubit: h.authCubit,
      myTeamsCubit: h.myTeamsCubit,
    );
    addTearDown(cubit.close);
    await _waitData(cubit);

    await cubit.removeMember(memberId: h.world.users.yacine.id);

    expect(cubit.state.value!.map((m) => m.fullName), <String>[
      'Amina',
      'Sara',
      'Karim',
    ]);
    expect(h.store.findMembership(team.id, h.world.users.yacine.id), isNull);
    // The same person is still in the other team they belong to.
    expect(
      h.store.findMembership(
        h.world.teams.studyGroup.id,
        h.world.users.yacine.id,
      ),
      isNotNull,
    );
  });

  test('nobody can remove themselves', () async {
    final h = makeTeamsScope(signInAs: (u) => u.amina);
    final team = h.world.teams.studyGroup;
    final cubit = TeamMembersCubit(
      teamId: team.id,
      repository: h.repository,
      authCubit: h.authCubit,
      myTeamsCubit: h.myTeamsCubit,
    );
    addTearDown(cubit.close);
    await _waitData(cubit);

    await expectLater(
      cubit.removeMember(memberId: h.world.users.amina.id),
      throwsA(
        isA<ApiError>().having((e) => e.kind, 'kind', ApiErrorKind.forbidden),
      ),
    );
  });

  test('a failed change throws and keeps the list as it was', () async {
    final h = makeTeamsScope(signInAs: (u) => u.amina);
    final team = h.world.teams.finalYearProject;
    final cubit = TeamMembersCubit(
      teamId: team.id,
      repository: h.repository,
      authCubit: h.authCubit,
      myTeamsCubit: h.myTeamsCubit,
    );
    addTearDown(cubit.close);
    await _waitData(cubit);

    h.controls.failNext();
    await expectLater(
      cubit.changeRole(memberId: h.world.users.yacine.id, role: Role.manager),
      throwsA(
        isA<ApiError>().having((e) => e.kind, 'kind', ApiErrorKind.network),
      ),
    );
    expect(_roleOf(cubit.state.value, h.world.users.yacine.id), Role.member);
  });

  test('a second change while one is running is ignored', () async {
    final h = makeTeamsScope(
      signInAs: (u) => u.amina,
      controls: MockControls(latency: const Duration(milliseconds: 20)),
    );
    final team = h.world.teams.finalYearProject;
    final cubit = TeamMembersCubit(
      teamId: team.id,
      repository: h.repository,
      authCubit: h.authCubit,
      myTeamsCubit: h.myTeamsCubit,
    );
    addTearDown(cubit.close);
    await _waitData(cubit);

    await Future.wait(<Future<void>>[
      cubit.changeRole(memberId: h.world.users.yacine.id, role: Role.manager),
      cubit.changeRole(memberId: h.world.users.yacine.id, role: Role.admin),
    ]);

    expect(
      h.store.findMembership(team.id, h.world.users.yacine.id)!.role,
      Role.manager,
    );
  });

  test('changing your own role refreshes the active team', () async {
    final h = makeTeamsScope(signInAs: (u) => u.amina);
    final team = h.world.teams.studyGroup; // a second Admin exists
    final mine = await h.repository.getTeam(
      userId: h.world.users.amina.id,
      teamId: team.id,
    );
    h.activeTeamCubit.select(mine);
    expect(h.activeTeamCubit.state.role, Role.admin);
    final cubit = TeamMembersCubit(
      teamId: team.id,
      repository: h.repository,
      authCubit: h.authCubit,
      myTeamsCubit: h.myTeamsCubit,
    );
    addTearDown(cubit.close);
    await _waitData(cubit);

    await cubit.changeRole(
      memberId: h.world.users.amina.id,
      role: Role.manager,
    );

    expect(h.activeTeamCubit.state.role, Role.manager);
    expect(h.activeTeamCubit.state.teamId, team.id);
  });

  test('another account gets its own list', () async {
    final h = makeTeamsScope(signInAs: (u) => u.amina);
    final team = h.world.teams.finalYearProject;
    final cubit = TeamMembersCubit(
      teamId: team.id,
      repository: h.repository,
      authCubit: h.authCubit,
      myTeamsCubit: h.myTeamsCubit,
    );
    addTearDown(cubit.close);
    final first = await _waitData(cubit);
    expect(first.firstWhere((m) => m.isCurrentUser).fullName, 'Amina');

    final secondFuture = cubit.stream.firstWhere((s) => !s.isLoading);
    h.authCubit.signIn(currentUserOf(h.world.users.sara));
    final secondState = await secondFuture;
    final second = secondState.value!;

    expect(second.firstWhere((m) => m.isCurrentUser).fullName, 'Sara');
    expect(second.where((m) => m.isCurrentUser), hasLength(1));
  });
}

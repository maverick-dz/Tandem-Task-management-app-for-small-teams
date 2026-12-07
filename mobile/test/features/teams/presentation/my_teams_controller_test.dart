import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/domain/models/team_with_role_model.dart';
import 'package:tandem/core/mock/fixtures/demo_teams.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/permissions/role.dart';
import 'package:tandem/features/teams/presentation/state/my_teams_controller.dart';

import 'teams_test_harness.dart';

Future<List<TeamWithRole>> _waitData(MyTeamsCubit cubit) async {
  if (!cubit.state.isLoading) {
    if (cubit.state.hasError) throw cubit.state.error!;
    if (cubit.state.hasValue) return cubit.state.value!;
  }
  final next = await cubit.stream.firstWhere((s) => !s.isLoading);
  if (next.hasError) throw next.error!;
  return next.value!;
}

void main() {
  test("loads the person's teams, oldest membership first", () async {
    final h = makeTeamsScope(signInAs: (u) => u.amina);

    final teams = await _waitData(h.myTeamsCubit);

    expect(teams.map((t) => t.id).toList(), <String>[
      h.world.teams.finalYearProject.id,
      h.world.teams.cafeAtlas.id,
      h.world.teams.neighbourhoodCleanup.id,
      h.world.teams.studyGroup.id,
    ]);
    expect(teams.first.role, Role.admin);
    // A team she is not in is not listed.
    expect(teams.any((t) => t.id == h.world.teams.volunteersOran.id), isFalse);
  });

  test('a person with no team gets an empty list', () async {
    final h = makeTeamsScope(signInAs: (u) => u.omar);
    expect(await _waitData(h.myTeamsCubit), isEmpty);
  });

  test('nobody signed in gets an empty list', () async {
    final h = makeTeamsScope();
    expect(await _waitData(h.myTeamsCubit), isEmpty);
  });

  test('building does not touch the active team', () async {
    final h = makeTeamsScope(signInAs: (u) => u.amina);
    await _waitData(h.myTeamsCubit);
    expect(h.activeTeamCubit.state.status, ActiveTeamStatus.unresolved);
  });

  test('reload stores the new list and resolves the active team', () async {
    final h = makeTeamsScope(signInAs: (u) => u.amina);
    await _waitData(h.myTeamsCubit);

    await h.repository.joinTeam(
      userId: h.world.users.amina.id,
      inviteCode: demoVolunteersOranInviteCode,
    );
    final teams = await h.myTeamsCubit.reload();

    expect(teams, hasLength(5));
    expect(h.myTeamsCubit.state.value, hasLength(5));
    final active = h.activeTeamCubit.state;
    expect(active.status, ActiveTeamStatus.selected);
    expect(active.teamId, h.world.teams.finalYearProject.id);
  });

  test('a failed reload throws and keeps the list as it was', () async {
    final h = makeTeamsScope(signInAs: (u) => u.amina);
    await _waitData(h.myTeamsCubit);

    h.controls.failNext();
    await expectLater(h.myTeamsCubit.reload(), throwsA(isA<ApiError>()));
    expect(h.myTeamsCubit.state.value, hasLength(4));
  });

  test('a reload that finishes after sign-out changes nothing', () async {
    final h = makeTeamsScope(
      signInAs: (u) => u.amina,
      controls: MockControls(latency: const Duration(milliseconds: 20)),
    );
    await _waitData(h.myTeamsCubit);

    final pending = h.myTeamsCubit.reload();
    h.authCubit.signOut();
    await pending;

    expect(h.activeTeamCubit.state.status, ActiveTeamStatus.unresolved);
  });

  test("another account never sees the previous account's teams", () async {
    final h = makeTeamsScope(signInAs: (u) => u.amina);
    expect(await _waitData(h.myTeamsCubit), hasLength(4));

    final nextFuture = h.myTeamsCubit.stream.firstWhere((s) => !s.isLoading);
    h.authCubit.signIn(currentUserOf(h.world.users.omar));
    final next = await nextFuture;

    expect(next.value, isEmpty);
  });
}

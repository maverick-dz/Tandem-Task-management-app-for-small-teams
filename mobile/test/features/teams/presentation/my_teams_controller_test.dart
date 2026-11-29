import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/fixtures/demo_teams.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/permissions/role.dart';
import 'package:tandem/features/teams/data/team_repository.dart';
import 'package:tandem/features/teams/presentation/state/my_teams_controller.dart';

import 'teams_test_harness.dart';

void main() {
  test("loads the person's teams, oldest membership first", () async {
    final h = makeTeamsContainer(signInAs: (u) => u.amina);

    final teams = await h.container.read(myTeamsControllerProvider.future);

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
    final h = makeTeamsContainer(signInAs: (u) => u.omar);
    expect(await h.container.read(myTeamsControllerProvider.future), isEmpty);
  });

  test('nobody signed in gets an empty list', () async {
    final h = makeTeamsContainer();
    expect(await h.container.read(myTeamsControllerProvider.future), isEmpty);
  });

  test('building does not touch the active team', () async {
    final h = makeTeamsContainer(signInAs: (u) => u.amina);
    await h.container.read(myTeamsControllerProvider.future);
    expect(
      h.container.read(activeTeamProvider).status,
      ActiveTeamStatus.unresolved,
    );
  });

  test('reload stores the new list and resolves the active team', () async {
    final h = makeTeamsContainer(signInAs: (u) => u.amina);
    await h.container.read(myTeamsControllerProvider.future);

    await h.container
        .read(teamRepositoryProvider)
        .joinTeam(
          userId: h.world.users.amina.id,
          inviteCode: demoVolunteersOranInviteCode,
        );
    final teams = await h.container
        .read(myTeamsControllerProvider.notifier)
        .reload();

    expect(teams, hasLength(5));
    expect(h.container.read(myTeamsControllerProvider).value, hasLength(5));
    final active = h.container.read(activeTeamProvider);
    expect(active.status, ActiveTeamStatus.selected);
    expect(active.teamId, h.world.teams.finalYearProject.id);
  });

  test('a failed reload throws and keeps the list as it was', () async {
    final h = makeTeamsContainer(signInAs: (u) => u.amina);
    await h.container.read(myTeamsControllerProvider.future);

    h.controls.failNext();
    await expectLater(
      h.container.read(myTeamsControllerProvider.notifier).reload(),
      throwsA(isA<ApiError>()),
    );
    expect(h.container.read(myTeamsControllerProvider).value, hasLength(4));
  });

  test('a reload that finishes after sign-out changes nothing', () async {
    final h = makeTeamsContainer(
      signInAs: (u) => u.amina,
      controls: MockControls(latency: const Duration(milliseconds: 20)),
    );
    await h.container.read(myTeamsControllerProvider.future);

    final pending = h.container
        .read(myTeamsControllerProvider.notifier)
        .reload();
    h.container.read(authStateProvider.notifier).signOut();
    await pending;

    expect(
      h.container.read(activeTeamProvider).status,
      ActiveTeamStatus.unresolved,
    );
  });

  test("another account never sees the previous account's teams", () async {
    final h = makeTeamsContainer(signInAs: (u) => u.amina);
    expect(
      await h.container.read(myTeamsControllerProvider.future),
      hasLength(4),
    );

    h.container
        .read(authStateProvider.notifier)
        .signIn(currentUserOf(h.world.users.omar));

    expect(await h.container.read(myTeamsControllerProvider.future), isEmpty);
  });
}

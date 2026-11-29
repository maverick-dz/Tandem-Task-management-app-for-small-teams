import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/models/team_member_view_model.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/permissions/role.dart';
import 'package:tandem/features/teams/data/team_repository.dart';
import 'package:tandem/features/teams/presentation/state/team_members_controller.dart';

import 'teams_test_harness.dart';

/// The provider is auto-dispose, so a test keeps it alive with a listener.
Future<List<TeamMemberView>> _load(ProviderContainer container, String teamId) {
  final sub = container.listen(
    teamMembersControllerProvider(teamId),
    (_, _) {},
  );
  addTearDown(sub.close);
  return container.read(teamMembersControllerProvider(teamId).future);
}

TeamMembersController _notifier(ProviderContainer container, String teamId) =>
    container.read(teamMembersControllerProvider(teamId).notifier);

Role? _roleOf(List<TeamMemberView>? list, String userId) =>
    list?.where((m) => m.userId == userId).firstOrNull?.role;

void main() {
  test('loads Admins first, then Managers, then Members by name', () async {
    final h = makeTeamsContainer(signInAs: (u) => u.amina);
    final team = h.world.teams.finalYearProject;

    final members = await _load(h.container, team.id);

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
    final h = makeTeamsContainer();
    expect(
      await _load(h.container, h.world.teams.finalYearProject.id),
      isEmpty,
    );
  });

  test('a stranger gets notFound', () async {
    final h = makeTeamsContainer(signInAs: (u) => u.omar);
    await expectLater(
      _load(h.container, h.world.teams.finalYearProject.id),
      throwsA(
        isA<ApiError>().having((e) => e.kind, 'kind', ApiErrorKind.notFound),
      ),
    );
  });

  test('changeRole saves and loads the list again', () async {
    final h = makeTeamsContainer(signInAs: (u) => u.amina);
    final team = h.world.teams.finalYearProject;
    await _load(h.container, team.id);

    await _notifier(
      h.container,
      team.id,
    ).changeRole(memberId: h.world.users.yacine.id, role: Role.manager);

    final shown = h.container.read(teamMembersControllerProvider(team.id));
    expect(_roleOf(shown.value, h.world.users.yacine.id), Role.manager);
    expect(
      h.store.findMembership(team.id, h.world.users.yacine.id)!.role,
      Role.manager,
    );
  });

  test(
    'demoting the only Admin throws LAST_ADMIN and changes nothing',
    () async {
      final h = makeTeamsContainer(signInAs: (u) => u.amina);
      final team = h.world.teams.finalYearProject;
      await _load(h.container, team.id);

      await expectLater(
        _notifier(
          h.container,
          team.id,
        ).changeRole(memberId: h.world.users.amina.id, role: Role.member),
        throwsA(
          isA<ApiError>().having((e) => e.kind, 'kind', ApiErrorKind.lastAdmin),
        ),
      );

      final shown = h.container.read(teamMembersControllerProvider(team.id));
      expect(_roleOf(shown.value, h.world.users.amina.id), Role.admin);
    },
  );

  test('a Manager may not change roles or remove people', () async {
    final h = makeTeamsContainer(signInAs: (u) => u.amina);
    final team = h.world.teams.cafeAtlas; // Amina is a Manager here
    await _load(h.container, team.id);
    final notifier = _notifier(h.container, team.id);

    for (final action in <Future<void> Function()>[
      () => notifier.changeRole(
        memberId: h.world.users.karim.id,
        role: Role.manager,
      ),
      () => notifier.removeMember(memberId: h.world.users.karim.id),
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
    final h = makeTeamsContainer(signInAs: (u) => u.amina);
    final team = h.world.teams.finalYearProject;
    await _load(h.container, team.id);

    await _notifier(
      h.container,
      team.id,
    ).removeMember(memberId: h.world.users.yacine.id);

    final shown = h.container.read(teamMembersControllerProvider(team.id));
    expect(shown.value!.map((m) => m.fullName), <String>[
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
    final h = makeTeamsContainer(signInAs: (u) => u.amina);
    final team = h.world.teams.studyGroup;
    await _load(h.container, team.id);

    await expectLater(
      _notifier(
        h.container,
        team.id,
      ).removeMember(memberId: h.world.users.amina.id),
      throwsA(
        isA<ApiError>().having((e) => e.kind, 'kind', ApiErrorKind.forbidden),
      ),
    );
  });

  test('a failed change throws and keeps the list as it was', () async {
    final h = makeTeamsContainer(signInAs: (u) => u.amina);
    final team = h.world.teams.finalYearProject;
    await _load(h.container, team.id);

    h.controls.failNext();
    await expectLater(
      _notifier(
        h.container,
        team.id,
      ).changeRole(memberId: h.world.users.yacine.id, role: Role.manager),
      throwsA(
        isA<ApiError>().having((e) => e.kind, 'kind', ApiErrorKind.network),
      ),
    );
    final shown = h.container.read(teamMembersControllerProvider(team.id));
    expect(_roleOf(shown.value, h.world.users.yacine.id), Role.member);
  });

  test('a second change while one is running is ignored', () async {
    final h = makeTeamsContainer(
      signInAs: (u) => u.amina,
      controls: MockControls(latency: const Duration(milliseconds: 20)),
    );
    final team = h.world.teams.finalYearProject;
    await _load(h.container, team.id);
    final notifier = _notifier(h.container, team.id);

    await Future.wait(<Future<void>>[
      notifier.changeRole(
        memberId: h.world.users.yacine.id,
        role: Role.manager,
      ),
      notifier.changeRole(memberId: h.world.users.yacine.id, role: Role.admin),
    ]);

    expect(
      h.store.findMembership(team.id, h.world.users.yacine.id)!.role,
      Role.manager,
    );
  });

  test('changing your own role refreshes the active team', () async {
    final h = makeTeamsContainer(signInAs: (u) => u.amina);
    final team = h.world.teams.studyGroup; // a second Admin exists
    final mine = await h.container
        .read(teamRepositoryProvider)
        .getTeam(userId: h.world.users.amina.id, teamId: team.id);
    h.container.read(activeTeamProvider.notifier).select(mine);
    expect(h.container.read(activeTeamProvider).role, Role.admin);
    await _load(h.container, team.id);

    await _notifier(
      h.container,
      team.id,
    ).changeRole(memberId: h.world.users.amina.id, role: Role.manager);

    expect(h.container.read(activeTeamProvider).role, Role.manager);
    expect(h.container.read(activeTeamProvider).teamId, team.id);
  });

  test('another account gets its own list', () async {
    final h = makeTeamsContainer(signInAs: (u) => u.amina);
    final team = h.world.teams.finalYearProject;
    final first = await _load(h.container, team.id);
    expect(first.firstWhere((m) => m.isCurrentUser).fullName, 'Amina');

    h.container
        .read(authStateProvider.notifier)
        .signIn(currentUserOf(h.world.users.sara));
    final second = await h.container.read(
      teamMembersControllerProvider(team.id).future,
    );

    expect(second.firstWhere((m) => m.isCurrentUser).fullName, 'Sara');
    expect(second.where((m) => m.isCurrentUser), hasLength(1));
  });
}

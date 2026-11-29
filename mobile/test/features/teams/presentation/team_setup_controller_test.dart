import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/enums/team_purpose.dart';
import 'package:tandem/core/domain/models/team_with_role_model.dart';
import 'package:tandem/core/domain/validation/field_validators.dart';
import 'package:tandem/core/mock/fixtures/demo_fixtures.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/permissions/role.dart';
import 'package:tandem/features/teams/data/mock_team_repository.dart';
import 'package:tandem/features/teams/data/team_repository.dart';
import 'package:tandem/features/teams/presentation/state/team_setup_controller.dart';

import 'teams_test_harness.dart';

/// Creating works, but the follow-up list fails: the person must not end up
/// with two teams after a retry.
class _ListFails extends MockTeamRepository {
  _ListFails({required super.store, required super.controls});

  int listCalls = 0;

  @override
  Future<List<TeamWithRole>> listMyTeams({required String userId}) async {
    listCalls++;
    throw const ApiError.network();
  }
}

void main() {
  ({
    ProviderContainer container,
    TeamSetupController controller,
    DemoWorld world,
    MockStore store,
    MockControls controls,
  })
  setUpOmar({MockControls? controls}) {
    final h = makeTeamsContainer(signInAs: (u) => u.omar, controls: controls);
    // autoDispose: keep it alive for the test.
    h.container.listen(teamSetupControllerProvider, (_, _) {});
    return (
      container: h.container,
      controller: h.container.read(teamSetupControllerProvider.notifier),
      world: h.world,
      store: h.store,
      controls: h.controls,
    );
  }

  test('starts with the default purpose and no messages', () {
    final t = setUpOmar();
    final state = t.container.read(teamSetupControllerProvider);
    expect(state.purpose, TeamPurpose.other);
    expect(state.submitting, isFalse);
    expect(state.error, isNull);
    expect(state.nameIssue, isNull);
  });

  test('selectPurpose changes the purpose', () {
    final t = setUpOmar();
    t.controller.selectPurpose(TeamPurpose.volunteerGroup);
    expect(
      t.container.read(teamSetupControllerProvider).purpose,
      TeamPurpose.volunteerGroup,
    );
  });

  test(
    'an empty or blank name is rejected without creating anything',
    () async {
      final t = setUpOmar();
      for (final name in <String>['', '   ']) {
        expect(await t.controller.submit(name: name), isNull);
        expect(
          t.container.read(teamSetupControllerProvider).nameIssue,
          FieldIssue.required,
        );
      }
      expect(t.store.teamsOf(t.world.users.omar.id), isEmpty);
    },
  );

  test('a name of 81 characters is rejected, 80 is accepted', () async {
    final t = setUpOmar();
    expect(await t.controller.submit(name: 'a' * 81), isNull);
    expect(
      t.container.read(teamSetupControllerProvider).nameIssue,
      FieldIssue.tooLong,
    );
    expect(await t.controller.submit(name: 'a' * 80), isNotNull);
  });

  test('80 emoji count as 80 characters, not 160', () async {
    final t = setUpOmar();
    expect(await t.controller.submit(name: '😀' * 80), isNotNull);
  });

  test('creates the team trimmed, as Admin, and makes it active', () async {
    final t = setUpOmar();
    t.controller.selectPurpose(TeamPurpose.smallBusiness);

    final created = await t.controller.submit(name: '  Studio 4 Capstone  ');

    expect(created, isNotNull);
    expect(created!.name, 'Studio 4 Capstone');
    expect(created.role, Role.admin);
    expect(created.memberCount, 1);
    expect(created.team.purpose, TeamPurpose.smallBusiness);

    final active = t.container.read(activeTeamProvider);
    expect(active.status, ActiveTeamStatus.selected);
    expect(active.teamId, created.id);
    expect(active.role, Role.admin);
    expect(active.teamName, 'Studio 4 Capstone');
    expect(t.container.read(teamSetupControllerProvider).submitting, isFalse);
  });

  test('a second submit while the first runs is ignored', () async {
    final t = setUpOmar();
    final first = t.controller.submit(name: 'Study');
    final second = t.controller.submit(name: 'Study');

    expect(await second, isNull);
    expect(await first, isNotNull);
    expect(t.store.teamsOf(t.world.users.omar.id), hasLength(1));
  });

  test('a network failure keeps the form usable and a retry works', () async {
    final t = setUpOmar();
    t.controls.failNext();

    expect(await t.controller.submit(name: 'Study'), isNull);
    final failed = t.container.read(teamSetupControllerProvider);
    expect(failed.error?.kind, ApiErrorKind.network);
    expect(failed.submitting, isFalse);
    expect(t.store.teamsOf(t.world.users.omar.id), isEmpty);

    expect(await t.controller.submit(name: 'Study'), isNotNull);
    expect(t.container.read(teamSetupControllerProvider).error, isNull);
  });

  test('editing the name clears the messages', () async {
    final t = setUpOmar();
    await t.controller.submit(name: '');
    expect(t.container.read(teamSetupControllerProvider).nameIssue, isNotNull);

    t.controller.clearMessages();
    expect(t.container.read(teamSetupControllerProvider).nameIssue, isNull);
    expect(
      t.container.read(teamSetupControllerProvider).purpose,
      TeamPurpose.other,
    );
  });

  test('a failed reload after creating still activates the new team', () async {
    final h = makeTeamsContainer(signInAs: (u) => u.omar);
    final repo = _ListFails(store: h.store, controls: h.controls);
    final container = ProviderContainer(
      overrides: [teamRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    container
        .read(authStateProvider.notifier)
        .signIn(currentUserOf(h.world.users.omar));
    container.listen(teamSetupControllerProvider, (_, _) {});

    final created = await container
        .read(teamSetupControllerProvider.notifier)
        .submit(name: 'Study');

    expect(repo.listCalls, 1);
    expect(created, isNotNull);
    expect(created!.role, Role.admin);
    expect(container.read(activeTeamProvider).teamId, created.id);
    expect(h.store.teamsOf(h.world.users.omar.id), hasLength(1));
  });

  test('an answer that arrives after sign-out is dropped', () async {
    final t = setUpOmar(
      controls: MockControls(latency: const Duration(milliseconds: 20)),
    );
    final pending = t.controller.submit(name: 'Study');
    t.container.read(authStateProvider.notifier).signOut();

    expect(await pending, isNull);
    expect(
      t.container.read(activeTeamProvider).status,
      ActiveTeamStatus.unresolved,
    );
  });

  test('a different account starts from a clean form', () {
    final t = setUpOmar();
    t.controller.selectPurpose(TeamPurpose.volunteerGroup);

    t.container
        .read(authStateProvider.notifier)
        .signIn(currentUserOf(t.world.users.amina));

    expect(
      t.container.read(teamSetupControllerProvider).purpose,
      TeamPurpose.other,
    );
  });
}

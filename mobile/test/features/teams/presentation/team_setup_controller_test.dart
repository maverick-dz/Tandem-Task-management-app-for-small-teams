import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/enums/team_purpose.dart';
import 'package:tandem/core/domain/models/team_with_role_model.dart';
import 'package:tandem/core/domain/validation/field_validators.dart';
import 'package:tandem/core/mock/fixtures/demo_fixtures.dart';
import 'package:tandem/core/mock/mock_clock.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/mock_ids.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/permissions/role.dart';
import 'package:tandem/core/storage/settings_cubit.dart';
import 'package:tandem/core/storage/settings_store.dart';
import 'package:tandem/features/teams/data/mock_team_repository.dart';
import 'package:tandem/features/teams/data/team_repository.dart';
import 'package:tandem/features/teams/presentation/state/my_teams_controller.dart';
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
    AuthCubit authCubit,
    ActiveTeamCubit activeTeamCubit,
    TeamSetupCubit cubit,
    DemoWorld world,
    MockStore store,
    MockControls controls,
  })
  setUpOmar({MockControls? controls, TeamRepository? repository}) {
    final h = makeTeamsScope(
      signInAs: (u) => u.omar,
      controls: controls,
      repository: repository,
    );
    final cubit = TeamSetupCubit(
      repository: h.repository,
      authCubit: h.authCubit,
      activeTeamCubit: h.activeTeamCubit,
      myTeamsCubit: h.myTeamsCubit,
    );
    addTearDown(cubit.close);
    return (
      authCubit: h.authCubit,
      activeTeamCubit: h.activeTeamCubit,
      cubit: cubit,
      world: h.world,
      store: h.store,
      controls: h.controls,
    );
  }

  test('starts with the default purpose and no messages', () {
    final t = setUpOmar();
    final state = t.cubit.state;
    expect(state.purpose, TeamPurpose.other);
    expect(state.submitting, isFalse);
    expect(state.error, isNull);
    expect(state.nameIssue, isNull);
  });

  test('selectPurpose changes the purpose', () {
    final t = setUpOmar();
    t.cubit.selectPurpose(TeamPurpose.volunteerGroup);
    expect(t.cubit.state.purpose, TeamPurpose.volunteerGroup);
  });

  test(
    'an empty or blank name is rejected without creating anything',
    () async {
      final t = setUpOmar();
      for (final name in <String>['', '   ']) {
        expect(await t.cubit.submit(name: name), isNull);
        expect(t.cubit.state.nameIssue, FieldIssue.required);
      }
      expect(t.store.teamsOf(t.world.users.omar.id), isEmpty);
    },
  );

  test('a name of 81 characters is rejected, 80 is accepted', () async {
    final t = setUpOmar();
    expect(await t.cubit.submit(name: 'a' * 81), isNull);
    expect(t.cubit.state.nameIssue, FieldIssue.tooLong);
    expect(await t.cubit.submit(name: 'a' * 80), isNotNull);
  });

  test('80 emoji count as 80 characters, not 160', () async {
    final t = setUpOmar();
    expect(await t.cubit.submit(name: '😀' * 80), isNotNull);
  });

  test('creates the team trimmed, as Admin, and makes it active', () async {
    final t = setUpOmar();
    t.cubit.selectPurpose(TeamPurpose.smallBusiness);

    final created = await t.cubit.submit(name: '  Studio 4 Capstone  ');

    expect(created, isNotNull);
    expect(created!.name, 'Studio 4 Capstone');
    expect(created.role, Role.admin);
    expect(created.memberCount, 1);
    expect(created.team.purpose, TeamPurpose.smallBusiness);

    final active = t.activeTeamCubit.state;
    expect(active.status, ActiveTeamStatus.selected);
    expect(active.teamId, created.id);
    expect(active.role, Role.admin);
    expect(active.teamName, 'Studio 4 Capstone');
    expect(t.cubit.state.submitting, isFalse);
  });

  test('a second submit while the first runs is ignored', () async {
    final t = setUpOmar();
    final first = t.cubit.submit(name: 'Study');
    final second = t.cubit.submit(name: 'Study');

    expect(await second, isNull);
    expect(await first, isNotNull);
    expect(t.store.teamsOf(t.world.users.omar.id), hasLength(1));
  });

  test('a network failure keeps the form usable and a retry works', () async {
    final t = setUpOmar();
    t.controls.failNext();

    expect(await t.cubit.submit(name: 'Study'), isNull);
    final failed = t.cubit.state;
    expect(failed.error?.kind, ApiErrorKind.network);
    expect(failed.submitting, isFalse);
    expect(t.store.teamsOf(t.world.users.omar.id), isEmpty);

    expect(await t.cubit.submit(name: 'Study'), isNotNull);
    expect(t.cubit.state.error, isNull);
  });

  test('editing the name clears the messages', () async {
    final t = setUpOmar();
    await t.cubit.submit(name: '');
    expect(t.cubit.state.nameIssue, isNotNull);

    t.cubit.clearMessages();
    expect(t.cubit.state.nameIssue, isNull);
    expect(t.cubit.state.purpose, TeamPurpose.other);
  });

  test('a failed reload after creating still activates the new team', () async {
    final clock = ManualMockClock(DateTime.utc(2026, 11, 28, 12));
    final store = MockStore(clock: clock, ids: MockIdGenerator());
    final world = seedDemoFixtures(store);
    final controls = MockControls.instant();
    final repo = _ListFails(store: store, controls: controls);
    final settingsCubit = SettingsCubit(store: InMemorySettingsStore());
    final authCubit = AuthCubit(settings: settingsCubit, store: store)
      ..signIn(currentUserOf(world.users.omar));
    final activeTeamCubit = ActiveTeamCubit(authCubit: authCubit);
    final myTeamsCubit = MyTeamsCubit(
      repository: repo,
      authCubit: authCubit,
      activeTeamCubit: activeTeamCubit,
    );
    final cubit = TeamSetupCubit(
      repository: repo,
      authCubit: authCubit,
      activeTeamCubit: activeTeamCubit,
      myTeamsCubit: myTeamsCubit,
    );
    addTearDown(() async {
      await cubit.close();
      await myTeamsCubit.close();
      await activeTeamCubit.close();
      await authCubit.close();
      await settingsCubit.close();
    });
    await Future<void>.delayed(Duration.zero);
    repo.listCalls = 0;

    final created = await cubit.submit(name: 'Study');

    expect(repo.listCalls, greaterThanOrEqualTo(1));
    expect(created, isNotNull);
    expect(created!.role, Role.admin);
    expect(activeTeamCubit.state.teamId, created.id);
    expect(store.teamsOf(world.users.omar.id), hasLength(1));
  });

  test('an answer that arrives after sign-out is dropped', () async {
    final t = setUpOmar(
      controls: MockControls(latency: const Duration(milliseconds: 20)),
    );
    final pending = t.cubit.submit(name: 'Study');
    t.authCubit.signOut();

    expect(await pending, isNull);
    expect(t.activeTeamCubit.state.status, ActiveTeamStatus.unresolved);
  });

  test('a different account starts from a clean form', () async {
    final t = setUpOmar();
    t.cubit.selectPurpose(TeamPurpose.volunteerGroup);

    t.authCubit.signIn(currentUserOf(t.world.users.amina));
    await Future<void>.delayed(Duration.zero);

    expect(t.cubit.state.purpose, TeamPurpose.other);
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/mock/fixtures/demo_fixtures.dart';
import 'package:tandem/core/mock/mock_clock.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/mock_ids.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/features/notifications/data/mock_alerts_repository.dart';

void main() {
  late MockControls controls;
  late MockStore store;
  late DemoWorld world;
  late MockAlertsRepository repo;

  setUp(() {
    controls = MockControls.instant();
    store = MockStore(
      clock: ManualMockClock(DateTime.utc(2026, 11, 28, 12)),
      ids: MockIdGenerator(),
    );
    world = seedDemoFixtures(store);
    repo = MockAlertsRepository(store: store, controls: controls);
  });

  group('listMyTeamIds', () {
    test('gives the ids of the teams of the person', () async {
      final ids = await repo.listMyTeamIds(userId: world.users.amina.id);
      final expected = store
          .teamsOf(world.users.amina.id)
          .map((e) => e.team.id)
          .toSet();
      expect(ids, expected);
      expect(ids, hasLength(4));
      expect(ids, isNot(contains(world.teams.volunteersOran.id)));
    });

    test('a person with no teams gets an empty set', () async {
      expect(await repo.listMyTeamIds(userId: world.users.omar.id), isEmpty);
    });

    test('leaves out an archived team and a team the person left', () async {
      final amina = world.users.amina.id;
      store.archiveTeam(world.teams.cafeAtlas.id);
      store.removeMember(world.teams.studyGroup.id, amina);

      final ids = await repo.listMyTeamIds(userId: amina);

      expect(ids, isNot(contains(world.teams.cafeAtlas.id)));
      expect(ids, isNot(contains(world.teams.studyGroup.id)));
      expect(ids, hasLength(2));
    });

    test('fails with a network error when asked to', () async {
      controls.failNext();
      await expectLater(
        repo.listMyTeamIds(userId: world.users.amina.id),
        throwsA(
          isA<ApiError>().having((e) => e.kind, 'kind', ApiErrorKind.network),
        ),
      );
    });

    test('an unknown person is unauthenticated', () async {
      await expectLater(
        repo.listMyTeamIds(userId: 'nobody'),
        throwsA(
          isA<ApiError>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.unauthenticated,
          ),
        ),
      );
    });
  });
}

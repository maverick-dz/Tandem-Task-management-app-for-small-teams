import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/enums/notification_type.dart';
import 'package:tandem/core/mock/fixtures/demo_fixtures.dart';
import 'package:tandem/core/mock/fixtures/demo_users.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/core/mock/records/user_record.dart';
import 'package:tandem/core/permissions/role.dart';
import 'package:tandem/features/teams/presentation/state/join_team_controller.dart';

import 'teams_test_harness.dart';

typedef _Setup = ({
  ProviderContainer container,
  JoinTeamController controller,
  DemoWorld world,
  MockStore store,
  MockControls controls,
});

_Setup _setUp(
  UserRecord Function(DemoUsers users) who, {
  MockControls? controls,
}) {
  final h = makeTeamsContainer(signInAs: who, controls: controls);
  // autoDispose: keep it alive for the test.
  h.container.listen(joinTeamControllerProvider, (_, _) {});
  return (
    container: h.container,
    controller: h.container.read(joinTeamControllerProvider.notifier),
    world: h.world,
    store: h.store,
    controls: h.controls,
  );
}

int _memberJoinedAlerts(MockStore store, String userId, String teamId) => store
    .notificationsOf(userId)
    .where((n) => n.type == NotificationType.memberJoined && n.teamId == teamId)
    .length;

void main() {
  group('extractInviteCodeFromLink', () {
    const cases = <String, String>{
      'tandem.example/join/QX47MP': 'QX47MP',
      'https://tandem.example/join/QX47MP': 'QX47MP',
      '  https://tandem.example/join/QX47MP/ ': 'QX47MP',
      'https://tandem.example/join/QX47MP?ref=1#top': 'QX47MP',
      // No slash: a code pasted into the link field.
      'qx47mp': 'qx47mp',
      '': '',
      '   ': '',
      '/': '',
    };
    cases.forEach((input, expected) {
      test('"$input" gives "$expected"', () {
        expect(extractInviteCodeFromLink(input), expected);
      });
    });
  });

  test('starts clean', () {
    final t = _setUp((u) => u.omar);
    final state = t.container.read(joinTeamControllerProvider);
    expect(state.submitting, isFalse);
    expect(state.error, isNull);
    expect(state.codeIssue, isNull);
  });

  test('joins with a messy code, as a Member, and makes it active', () async {
    final t = _setUp((u) => u.amina);
    final oran = t.world.teams.volunteersOran;

    final joined = await t.controller.submit(code: ' ht6-nq2 ', link: '');

    expect(joined, isNotNull);
    expect(joined!.id, oran.id);
    expect(joined.role, Role.member);
    expect(
      t.store.findMembership(oran.id, t.world.users.amina.id)?.role,
      Role.member,
    );
    final active = t.container.read(activeTeamProvider);
    expect(active.status, ActiveTeamStatus.selected);
    expect(active.teamId, oran.id);
    expect(active.role, Role.member);
    final state = t.container.read(joinTeamControllerProvider);
    expect(state.submitting, isFalse);
    expect(state.codeIssue, isNull);
    expect(state.error, isNull);
  });

  test('the Admin of the team is told that someone joined', () async {
    final t = _setUp((u) => u.amina);
    final oran = t.world.teams.volunteersOran.id;
    final lina = t.world.users.lina.id; // the Admin of Volunteers Oran
    final before = _memberJoinedAlerts(t.store, lina, oran);

    await t.controller.submit(code: 'HT6NQ2', link: '');

    expect(_memberJoinedAlerts(t.store, lina, oran), before + 1);
    final alert = t.store
        .notificationsOf(lina)
        .firstWhere((n) => n.type == NotificationType.memberJoined);
    expect(alert.actorId, t.world.users.amina.id);
    expect(alert.readAt, isNull);
  });

  test('joins from an invite link when the code field is empty', () async {
    final t = _setUp((u) => u.omar);
    final joined = await t.controller.submit(
      code: '  ',
      link: 'https://tandem.example/join/HT6NQ2',
    );
    expect(joined?.id, t.world.teams.volunteersOran.id);
  });

  test('the code field wins when both fields have text', () async {
    final t = _setUp((u) => u.omar);
    final joined = await t.controller.submit(
      code: 'HT6NQ2',
      link: 'tandem.example/join/QX47MP',
    );
    expect(joined?.id, t.world.teams.volunteersOran.id);
    final mine = t.store.teamsOf(t.world.users.omar.id);
    expect(mine, hasLength(1));
  });

  test('a badly formed code is rejected without asking the network', () async {
    final t = _setUp((u) => u.amina);
    t.controls.failNetwork = true; // a network call would show a banner
    for (final code in <String>['AB10OI', 'ABCDE', '', '   ']) {
      final joined = await t.controller.submit(code: code, link: '');
      expect(joined, isNull, reason: code);
      final state = t.container.read(joinTeamControllerProvider);
      expect(state.codeIssue, JoinCodeIssue.invalid, reason: code);
      expect(state.error, isNull, reason: code);
      expect(state.issueOnLink, isFalse, reason: code);
    }
  });

  test('an unknown code looks the same as a badly formed one', () async {
    final t = _setUp((u) => u.amina);
    final before = t.store.teamsOf(t.world.users.amina.id).length;

    final joined = await t.controller.submit(code: 'ZZZZZZ', link: '');

    expect(joined, isNull);
    final state = t.container.read(joinTeamControllerProvider);
    expect(state.codeIssue, JoinCodeIssue.invalid);
    expect(state.error, isNull);
    expect(t.store.teamsOf(t.world.users.amina.id), hasLength(before));
  });

  test('a bad link puts the message on the link field', () async {
    final t = _setUp((u) => u.amina);
    await t.controller.submit(code: '', link: 'tandem.example/join/NOPE');
    final state = t.container.read(joinTeamControllerProvider);
    expect(state.codeIssue, JoinCodeIssue.invalid);
    expect(state.issueOnLink, isTrue);
  });

  test(
    'a team the person is already in is reported, nothing changes',
    () async {
      final t = _setUp((u) => u.amina);
      final finalYear = t.world.teams.finalYearProject;
      final members = t.store.memberCount(finalYear.id);
      final alerts = t.store.notificationsOf(t.world.users.sara.id).length;

      final joined = await t.controller.submit(code: 'QX47MP', link: '');

      expect(joined, isNull);
      final state = t.container.read(joinTeamControllerProvider);
      expect(state.codeIssue, JoinCodeIssue.alreadyMember);
      expect(state.error, isNull);
      expect(t.store.memberCount(finalYear.id), members);
      expect(t.store.notificationsOf(t.world.users.sara.id), hasLength(alerts));
      expect(t.container.read(activeTeamProvider).isSelected, isFalse);
    },
  );

  test('a network failure is a banner, and a retry works', () async {
    final t = _setUp((u) => u.amina);
    t.controls.failNetwork = true;

    final failed = await t.controller.submit(code: 'HT6NQ2', link: '');

    expect(failed, isNull);
    var state = t.container.read(joinTeamControllerProvider);
    expect(state.error, isNotNull);
    expect(state.codeIssue, isNull);
    expect(state.submitting, isFalse);
    expect(
      t.store.findMembership(
        t.world.teams.volunteersOran.id,
        t.world.users.amina.id,
      ),
      isNull,
    );
    expect(t.container.read(activeTeamProvider).isSelected, isFalse);

    t.controls.failNetwork = false;
    final retried = await t.controller.submit(code: 'HT6NQ2', link: '');
    expect(retried, isNotNull);
    state = t.container.read(joinTeamControllerProvider);
    expect(state.error, isNull);
  });

  test('clearMessages removes the message and the banner', () async {
    final t = _setUp((u) => u.amina);
    await t.controller.submit(code: 'ZZZZZZ', link: '');
    expect(t.container.read(joinTeamControllerProvider).codeIssue, isNotNull);

    t.controller.clearMessages();

    final state = t.container.read(joinTeamControllerProvider);
    expect(state.codeIssue, isNull);
    expect(state.error, isNull);
  });

  test('a second submit while one is running is ignored', () async {
    final t = _setUp(
      (u) => u.amina,
      controls: MockControls(latency: const Duration(milliseconds: 20)),
    );
    final oran = t.world.teams.volunteersOran.id;
    final lina = t.world.users.lina.id;
    final before = _memberJoinedAlerts(t.store, lina, oran);

    final first = t.controller.submit(code: 'HT6NQ2', link: '');
    expect(t.container.read(joinTeamControllerProvider).submitting, isTrue);
    final second = await t.controller.submit(code: 'HT6NQ2', link: '');
    final firstResult = await first;

    expect(second, isNull);
    expect(firstResult, isNotNull);
    expect(_memberJoinedAlerts(t.store, lina, oran), before + 1);
  });

  test('an answer that arrives after sign-out is dropped', () async {
    final t = _setUp(
      (u) => u.amina,
      controls: MockControls(latency: const Duration(milliseconds: 20)),
    );

    final pending = t.controller.submit(code: 'HT6NQ2', link: '');
    t.container.read(authStateProvider.notifier).signOut();
    final result = await pending;

    expect(result, isNull);
    expect(
      t.container.read(activeTeamProvider).status,
      ActiveTeamStatus.unresolved,
    );
  });
}

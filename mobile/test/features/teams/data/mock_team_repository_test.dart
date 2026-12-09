import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/di/app_dependencies.dart';
import 'package:tandem/core/domain/constraints/neon_constraints.dart';
import 'package:tandem/core/domain/enums/notification_type.dart';
import 'package:tandem/core/domain/enums/team_purpose.dart';
import 'package:tandem/core/mock/fixtures/demo_fixtures.dart';
import 'package:tandem/core/mock/fixtures/demo_teams.dart';
import 'package:tandem/core/mock/mock_clock.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/mock_errors.dart';
import 'package:tandem/core/mock/mock_ids.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/permissions/role.dart';
import 'package:tandem/features/teams/data/cached_team_repository.dart';
import 'package:tandem/features/teams/data/mock_team_repository.dart';

Matcher _apiError(ApiErrorKind kind, {String? code}) => isA<ApiError>()
    .having((e) => e.kind, 'kind', kind)
    .having((e) => e.code, 'code', code == null ? anything : equals(code));

void main() {
  late ManualMockClock clock;
  late MockControls controls;
  late MockStore store;
  late DemoWorld world;
  late MockTeamRepository repo;

  late String amina;
  late String sara;
  late String yacine;
  late String karim;
  late String lina;
  late String nadir;
  late String ines;
  late String omar;
  late String finalYear;
  late String cafe;
  late String cleanup;
  late String study;
  late String oran;

  setUp(() {
    clock = ManualMockClock(DateTime.utc(2026, 11, 28, 12));
    controls = MockControls.instant();
    store = MockStore(clock: clock, ids: MockIdGenerator());
    world = seedDemoFixtures(store);
    repo = MockTeamRepository(store: store, controls: controls);
    amina = world.users.amina.id;
    sara = world.users.sara.id;
    yacine = world.users.yacine.id;
    karim = world.users.karim.id;
    lina = world.users.lina.id;
    nadir = world.users.nadir.id;
    ines = world.users.ines.id;
    omar = world.users.omar.id;
    finalYear = world.teams.finalYearProject.id;
    cafe = world.teams.cafeAtlas.id;
    cleanup = world.teams.neighbourhoodCleanup.id;
    study = world.teams.studyGroup.id;
    oran = world.teams.volunteersOran.id;
  });

  Future<List<String>> memberIds(String viewer, String teamId) async => [
    for (final m in await repo.listMembers(userId: viewer, teamId: teamId))
      m.userId,
  ];

  group('listMyTeams', () {
    test('lists the teams of the person, oldest membership first', () async {
      final teams = await repo.listMyTeams(userId: amina);
      expect(teams.map((t) => t.id).toList(), <String>[
        finalYear,
        cafe,
        cleanup,
        study,
      ]);
      expect(teams.map((t) => t.role).toList(), <Role>[
        Role.admin,
        Role.manager,
        Role.member,
        Role.admin,
      ]);
      expect(teams.every((t) => t.memberCount == 4), isTrue);
      expect(teams.first.team.name, 'Final-year project');
      expect(teams.first.team.purpose, TeamPurpose.studentProject);
    });

    test('a team the person is not in is not listed', () async {
      final teams = await repo.listMyTeams(userId: amina);
      expect(teams.any((t) => t.id == oran), isFalse);
    });

    test('another person sees their own teams and roles', () async {
      final teams = await repo.listMyTeams(userId: nadir);
      expect(teams.map((t) => t.id).toList(), <String>[cleanup, study, oran]);
      expect(teams.every((t) => t.role == Role.member), isTrue);
    });

    test('a person with no teams gets an empty list', () async {
      expect(await repo.listMyTeams(userId: omar), isEmpty);
    });

    test('archived and deleted teams are left out', () async {
      store.archiveTeam(cafe);
      store.deleteTeam(cleanup);
      final teams = await repo.listMyTeams(userId: amina);
      expect(teams.map((t) => t.id).toList(), <String>[finalYear, study]);
    });

    test('an unknown or soft-deleted person is unauthenticated', () async {
      await expectLater(
        repo.listMyTeams(userId: 'nobody'),
        throwsA(_apiError(ApiErrorKind.unauthenticated)),
      );
      store.deleteUser(amina);
      await expectLater(
        repo.listMyTeams(userId: amina),
        throwsA(_apiError(ApiErrorKind.unauthenticated)),
      );
    });

    test('a network failure is an error, then it works again', () async {
      controls.failNext();
      await expectLater(
        repo.listMyTeams(userId: amina),
        throwsA(_apiError(ApiErrorKind.network)),
      );
      expect(await repo.listMyTeams(userId: amina), hasLength(4));
    });
  });

  group('getTeam', () {
    test('returns the team with the role of the person', () async {
      final team = await repo.getTeam(userId: amina, teamId: cafe);
      expect(team.name, 'Café Atlas');
      expect(team.role, Role.manager);
      expect(team.memberCount, 4);
    });

    test('a stranger and an unknown id get the same notFound', () async {
      ApiError? stranger;
      ApiError? unknown;
      try {
        await repo.getTeam(userId: amina, teamId: oran);
      } on ApiError catch (e) {
        stranger = e;
      }
      try {
        await repo.getTeam(userId: amina, teamId: 'no-such-team');
      } on ApiError catch (e) {
        unknown = e;
      }
      expect(stranger, isNotNull);
      expect(unknown, isNotNull);
      expect(stranger!.kind, ApiErrorKind.notFound);
      expect(unknown!.kind, stranger.kind);
      expect(unknown.code, stranger.code);
      expect(unknown.statusCode, stranger.statusCode);
    });

    test('a deleted team is not found, even for a member', () async {
      store.deleteTeam(cafe);
      await expectLater(
        repo.getTeam(userId: amina, teamId: cafe),
        throwsA(_apiError(ApiErrorKind.notFound)),
      );
    });
  });

  group('createTeam', () {
    test('creates the team and makes the creator its only Admin', () async {
      final team = await repo.createTeam(
        userId: omar,
        name: 'Thesis group',
        purpose: TeamPurpose.studentProject,
      );
      expect(team.name, 'Thesis group');
      expect(team.purpose, TeamPurpose.studentProject);
      final mine = await repo.listMyTeams(userId: omar);
      expect(mine, hasLength(1));
      expect(mine.single.id, team.id);
      expect(mine.single.role, Role.admin);
      expect(mine.single.memberCount, 1);
      final members = await repo.listMembers(userId: omar, teamId: team.id);
      expect(members.single.isLastAdmin, isTrue);
      expect(members.single.isCurrentUser, isTrue);
    });

    test('trims the name and keeps Arabic and emoji', () async {
      final team = await repo.createTeam(
        userId: omar,
        name: '  فريق 🚀  ',
        purpose: TeamPurpose.other,
      );
      expect(team.name, 'فريق 🚀');
    });

    test('accepts 80 characters and rejects 81', () async {
      final ok = await repo.createTeam(
        userId: omar,
        name: 'a' * teamNameMaxLength,
        purpose: TeamPurpose.other,
      );
      expect(ok.name.length, teamNameMaxLength);
      await expectLater(
        repo.createTeam(
          userId: omar,
          name: 'a' * (teamNameMaxLength + 1),
          purpose: TeamPurpose.other,
        ),
        throwsA(_apiError(ApiErrorKind.validation, code: codeValidation)),
      );
    });

    test('counts an emoji as one character, like Postgres', () async {
      final team = await repo.createTeam(
        userId: omar,
        name: '🚀' * teamNameMaxLength,
        purpose: TeamPurpose.other,
      );
      expect(team.name.runes.length, teamNameMaxLength);
    });

    test('rejects an empty or blank name and creates nothing', () async {
      for (final name in <String>['', '   ']) {
        await expectLater(
          repo.createTeam(userId: omar, name: name, purpose: TeamPurpose.other),
          throwsA(_apiError(ApiErrorKind.validation)),
        );
      }
      expect(await repo.listMyTeams(userId: omar), isEmpty);
    });

    test('a failed call creates no team', () async {
      controls.failNext();
      await expectLater(
        repo.createTeam(
          userId: omar,
          name: 'Thesis group',
          purpose: TeamPurpose.other,
        ),
        throwsA(_apiError(ApiErrorKind.network)),
      );
      expect(await repo.listMyTeams(userId: omar), isEmpty);
    });

    test('every team gets its own valid invite code', () async {
      final a = await repo.createTeam(
        userId: omar,
        name: 'One',
        purpose: TeamPurpose.other,
      );
      final b = await repo.createTeam(
        userId: omar,
        name: 'Two',
        purpose: TeamPurpose.other,
      );
      final codeA = (await repo.getInvite(userId: omar, teamId: a.id)).code;
      final codeB = (await repo.getInvite(userId: omar, teamId: b.id)).code;
      expect(inviteCodePattern.hasMatch(codeA), isTrue);
      expect(inviteCodePattern.hasMatch(codeB), isTrue);
      expect(codeA, isNot(codeB));
    });

    test('an unknown person cannot create a team', () async {
      await expectLater(
        repo.createTeam(
          userId: 'nobody',
          name: 'Ghost',
          purpose: TeamPurpose.other,
        ),
        throwsA(_apiError(ApiErrorKind.unauthenticated)),
      );
    });
  });

  group('joinTeam', () {
    test('joins as a Member and the team shows the new person', () async {
      final joined = await repo.joinTeam(
        userId: amina,
        inviteCode: demoVolunteersOranInviteCode,
      );
      expect(joined.id, oran);
      expect(joined.role, Role.member);
      expect(joined.memberCount, 4);
      final mine = await repo.listMyTeams(userId: amina);
      expect(mine.last.id, oran);
      expect(await memberIds(amina, oran), contains(amina));
    });

    test('ignores spaces, hyphens and letter case in the code', () async {
      final joined = await repo.joinTeam(
        userId: amina,
        inviteCode: ' ht6-nq2 ',
      );
      expect(joined.id, oran);
    });

    test('tells the Admins of the team, and nobody else', () async {
      final before = store.notificationsOf(lina).length;
      await repo.joinTeam(userId: amina, inviteCode: 'HT6NQ2');
      final alerts = store.notificationsOf(lina);
      expect(alerts.length, before + 1);
      final alert = alerts.first;
      expect(alert.type, NotificationType.memberJoined);
      expect(alert.teamId, oran);
      expect(alert.actorId, amina);
      expect(alert.readAt, isNull);
      // A Manager and a Member are not told. Neither is the joiner.
      expect(
        store
            .notificationsOf(ines)
            .any(
              (n) =>
                  n.type == NotificationType.memberJoined && n.teamId == oran,
            ),
        isFalse,
      );
      expect(
        store
            .notificationsOf(nadir)
            .any(
              (n) =>
                  n.type == NotificationType.memberJoined && n.teamId == oran,
            ),
        isFalse,
      );
      expect(
        store
            .notificationsOf(amina)
            .any(
              (n) =>
                  n.type == NotificationType.memberJoined && n.teamId == oran,
            ),
        isFalse,
      );
    });

    test('a badly formed code and an unknown code look the same', () async {
      final errors = <ApiError>[];
      for (final code in <String>['AB10OI', 'ABCDE', '', 'ZZZZZZ']) {
        try {
          await repo.joinTeam(userId: amina, inviteCode: code);
        } on ApiError catch (e) {
          errors.add(e);
        }
      }
      expect(errors, hasLength(4));
      for (final e in errors) {
        expect(e.kind, ApiErrorKind.notFound);
        expect(e.code, codeInvalidInviteCode);
        expect(e.statusCode, errors.first.statusCode);
      }
    });

    test('joining a team you are already in is ALREADY_MEMBER', () async {
      final before = store.notificationsOf(amina).length;
      await expectLater(
        repo.joinTeam(userId: amina, inviteCode: demoFinalYearInviteCode),
        throwsA(_apiError(ApiErrorKind.validation, code: codeAlreadyMember)),
      );
      expect(store.memberCount(finalYear), 4);
      expect(store.notificationsOf(amina).length, before);
    });

    test(
      'joining twice fails the second time and adds no second row',
      () async {
        await repo.joinTeam(userId: amina, inviteCode: 'HT6NQ2');
        await expectLater(
          repo.joinTeam(userId: amina, inviteCode: 'HT6NQ2'),
          throwsA(_apiError(ApiErrorKind.validation, code: codeAlreadyMember)),
        );
        expect(store.memberCount(oran), 4);
      },
    );

    test('an archived or deleted team cannot be joined', () async {
      store.archiveTeam(oran);
      await expectLater(
        repo.joinTeam(userId: amina, inviteCode: 'HT6NQ2'),
        throwsA(_apiError(ApiErrorKind.notFound, code: codeInvalidInviteCode)),
      );
    });

    test('a failed call joins nothing', () async {
      controls.failNext();
      await expectLater(
        repo.joinTeam(userId: amina, inviteCode: 'HT6NQ2'),
        throwsA(_apiError(ApiErrorKind.network)),
      );
      expect(store.findMembership(oran, amina), isNull);
      expect(store.memberCount(oran), 3);
    });

    test('a new Member cannot manage the team', () async {
      await repo.joinTeam(userId: amina, inviteCode: 'HT6NQ2');
      await expectLater(
        repo.getInvite(userId: amina, teamId: oran),
        throwsA(_apiError(ApiErrorKind.forbidden)),
      );
    });
  });

  group('listMembers', () {
    test('orders Admins, Managers, Members, then by name', () async {
      final members = await repo.listMembers(userId: amina, teamId: finalYear);
      expect(members.map((m) => m.userId).toList(), <String>[
        amina,
        sara,
        karim,
        yacine,
      ]);
      expect(members.map((m) => m.role).toList(), <Role>[
        Role.admin,
        Role.manager,
        Role.member,
        Role.member,
      ]);
    });

    test('marks the signed-in person and the last Admin', () async {
      final members = await repo.listMembers(userId: amina, teamId: finalYear);
      expect(members.where((m) => m.isCurrentUser).single.userId, amina);
      expect(members.where((m) => m.isLastAdmin).single.userId, amina);
      final asSara = await repo.listMembers(userId: sara, teamId: finalYear);
      expect(asSara.where((m) => m.isCurrentUser).single.userId, sara);
      expect(asSara.where((m) => m.isLastAdmin).single.userId, amina);
    });

    test('with two Admins nobody is the last Admin', () async {
      final members = await repo.listMembers(userId: amina, teamId: study);
      expect(members.map((m) => m.userId).toList(), <String>[
        amina,
        ines,
        yacine,
        nadir,
      ]);
      expect(members.any((m) => m.isLastAdmin), isFalse);
    });

    test('a Member may look at the list', () async {
      final members = await repo.listMembers(userId: nadir, teamId: study);
      expect(members, hasLength(4));
    });

    test('a stranger gets notFound', () async {
      await expectLater(
        repo.listMembers(userId: omar, teamId: finalYear),
        throwsA(_apiError(ApiErrorKind.notFound)),
      );
      await expectLater(
        repo.listMembers(userId: amina, teamId: oran),
        throwsA(_apiError(ApiErrorKind.notFound)),
      );
    });

    test('a soft-deleted person is not listed or counted', () async {
      store.deleteUser(sara);
      expect(await memberIds(amina, finalYear), <String>[amina, karim, yacine]);
      expect(
        (await repo.getTeam(userId: amina, teamId: finalYear)).memberCount,
        3,
      );
    });

    test('a soft-deleted Admin does not count as an Admin', () async {
      store.deleteUser(ines);
      final members = await repo.listMembers(userId: amina, teamId: study);
      expect(members.where((m) => m.isLastAdmin).single.userId, amina);
    });

    test('keeps Arabic and mixed names', () async {
      final members = await repo.listMembers(userId: amina, teamId: study);
      expect(
        members.firstWhere((m) => m.userId == nadir).fullName,
        'نذير بوزيد',
      );
      expect(
        members.firstWhere((m) => m.userId == ines).fullName,
        'إيناس Hamdi',
      );
    });
  });

  group('changeRole', () {
    test('an Admin changes a role and the list shows it', () async {
      final view = await repo.changeRole(
        userId: amina,
        teamId: finalYear,
        memberId: sara,
        role: Role.member,
      );
      expect(view.userId, sara);
      expect(view.role, Role.member);
      expect(view.isCurrentUser, isFalse);
      final members = await repo.listMembers(userId: amina, teamId: finalYear);
      expect(members.firstWhere((m) => m.userId == sara).role, Role.member);
    });

    test('the same role is a no-op', () async {
      final view = await repo.changeRole(
        userId: amina,
        teamId: finalYear,
        memberId: sara,
        role: Role.manager,
      );
      expect(view.role, Role.manager);
    });

    test('promotes a Member to Admin', () async {
      final view = await repo.changeRole(
        userId: amina,
        teamId: finalYear,
        memberId: yacine,
        role: Role.admin,
      );
      expect(view.role, Role.admin);
      expect(view.isLastAdmin, isFalse);
    });

    test('the last Admin cannot be demoted, even by themselves', () async {
      await expectLater(
        repo.changeRole(
          userId: amina,
          teamId: finalYear,
          memberId: amina,
          role: Role.manager,
        ),
        throwsA(
          isA<ApiError>()
              .having((e) => e.kind, 'kind', ApiErrorKind.lastAdmin)
              .having((e) => e.code, 'code', codeLastAdmin)
              .having((e) => e.statusCode, 'statusCode', 409)
              .having((e) => e.detail['team_ids'], 'team_ids', <String>[
                finalYear,
              ]),
        ),
      );
      expect(store.findMembership(finalYear, amina)!.role, Role.admin);
      expect(store.adminCount(finalYear), 1);
    });

    test('with a second Admin, self-demotion works', () async {
      final view = await repo.changeRole(
        userId: amina,
        teamId: study,
        memberId: amina,
        role: Role.manager,
      );
      expect(view.role, Role.manager);
      expect(view.isCurrentUser, isTrue);
      final members = await repo.listMembers(userId: ines, teamId: study);
      expect(members.where((m) => m.isLastAdmin).single.userId, ines);
    });

    test('after self-demotion the person can no longer change roles', () async {
      await repo.changeRole(
        userId: amina,
        teamId: study,
        memberId: amina,
        role: Role.member,
      );
      await expectLater(
        repo.changeRole(
          userId: amina,
          teamId: study,
          memberId: yacine,
          role: Role.manager,
        ),
        throwsA(_apiError(ApiErrorKind.forbidden)),
      );
    });

    test(
      'the Admin count never reaches zero through a chain of calls',
      () async {
        await repo.changeRole(
          userId: amina,
          teamId: study,
          memberId: ines,
          role: Role.member,
        );
        await expectLater(
          repo.changeRole(
            userId: amina,
            teamId: study,
            memberId: amina,
            role: Role.member,
          ),
          throwsA(_apiError(ApiErrorKind.lastAdmin)),
        );
        expect(store.adminCount(study), 1);
      },
    );

    test('a Manager and a Member are forbidden', () async {
      await expectLater(
        repo.changeRole(
          userId: amina,
          teamId: cafe,
          memberId: karim,
          role: Role.manager,
        ),
        throwsA(_apiError(ApiErrorKind.forbidden)),
      );
      await expectLater(
        repo.changeRole(
          userId: amina,
          teamId: cleanup,
          memberId: karim,
          role: Role.member,
        ),
        throwsA(_apiError(ApiErrorKind.forbidden)),
      );
      expect(store.findMembership(cafe, karim)!.role, Role.member);
    });

    test('a stranger gets notFound, not forbidden', () async {
      await expectLater(
        repo.changeRole(
          userId: omar,
          teamId: finalYear,
          memberId: sara,
          role: Role.member,
        ),
        throwsA(_apiError(ApiErrorKind.notFound)),
      );
    });

    test('a target who is not in the team is notFound', () async {
      await expectLater(
        repo.changeRole(
          userId: amina,
          teamId: finalYear,
          memberId: omar,
          role: Role.member,
        ),
        throwsA(_apiError(ApiErrorKind.notFound)),
      );
    });

    test('a failed call changes nothing', () async {
      controls.failNext();
      await expectLater(
        repo.changeRole(
          userId: amina,
          teamId: finalYear,
          memberId: sara,
          role: Role.member,
        ),
        throwsA(_apiError(ApiErrorKind.network)),
      );
      expect(store.findMembership(finalYear, sara)!.role, Role.manager);
    });
  });

  group('removeMember', () {
    test('an Admin removes a member, and only the membership goes', () async {
      final alertsBefore = store.notificationsOf(karim).length;
      await repo.removeMember(
        userId: amina,
        teamId: finalYear,
        memberId: karim,
      );
      expect(await memberIds(amina, finalYear), <String>[amina, sara, yacine]);
      expect(
        (await repo.getTeam(userId: amina, teamId: finalYear)).memberCount,
        3,
      );
      // His other memberships and his alerts are untouched.
      expect(store.findMembership(cafe, karim), isNotNull);
      expect(store.findMembership(cleanup, karim), isNotNull);
      expect(store.notificationsOf(karim).length, alertsBefore);
    });

    test('the removed person loses access to the team', () async {
      await repo.removeMember(
        userId: amina,
        teamId: finalYear,
        memberId: karim,
      );
      await expectLater(
        repo.getTeam(userId: karim, teamId: finalYear),
        throwsA(_apiError(ApiErrorKind.notFound)),
      );
      final teams = await repo.listMyTeams(userId: karim);
      expect(teams.any((t) => t.id == finalYear), isFalse);
    });

    test('a removed person can join again with the code', () async {
      await repo.removeMember(
        userId: amina,
        teamId: finalYear,
        memberId: karim,
      );
      final joined = await repo.joinTeam(
        userId: karim,
        inviteCode: demoFinalYearInviteCode,
      );
      expect(joined.role, Role.member);
    });

    test('an Admin may remove another Admin when one remains', () async {
      await repo.removeMember(userId: amina, teamId: study, memberId: ines);
      expect(await memberIds(amina, study), <String>[amina, yacine, nadir]);
    });

    test(
      'nobody can remove themselves, not even with a second Admin',
      () async {
        await expectLater(
          repo.removeMember(userId: amina, teamId: study, memberId: amina),
          throwsA(_apiError(ApiErrorKind.forbidden)),
        );
        await expectLater(
          repo.removeMember(userId: amina, teamId: finalYear, memberId: amina),
          throwsA(_apiError(ApiErrorKind.forbidden)),
        );
        expect(store.findMembership(study, amina), isNotNull);
        expect(store.findMembership(finalYear, amina), isNotNull);
      },
    );

    test('the last Admin cannot be taken out of the team', () async {
      // The repository offers no way to do it: only an Admin may remove, and
      // nobody removes themselves, so another Admin always remains. The store
      // still refuses at commit time.
      expect(
        () => store.removeMember(finalYear, amina),
        throwsA(_apiError(ApiErrorKind.lastAdmin, code: codeLastAdmin)),
      );
      expect(store.adminCount(finalYear), 1);
    });

    test('a Manager and a Member are forbidden', () async {
      await expectLater(
        repo.removeMember(userId: amina, teamId: cafe, memberId: lina),
        throwsA(_apiError(ApiErrorKind.forbidden)),
      );
      await expectLater(
        repo.removeMember(userId: amina, teamId: cleanup, memberId: nadir),
        throwsA(_apiError(ApiErrorKind.forbidden)),
      );
      expect(store.findMembership(cafe, lina), isNotNull);
    });

    test('a stranger gets notFound and a missing target is notFound', () async {
      await expectLater(
        repo.removeMember(userId: omar, teamId: finalYear, memberId: karim),
        throwsA(_apiError(ApiErrorKind.notFound)),
      );
      await expectLater(
        repo.removeMember(userId: amina, teamId: finalYear, memberId: omar),
        throwsA(_apiError(ApiErrorKind.notFound)),
      );
    });

    test('a failed call removes nobody', () async {
      controls.failNext();
      await expectLater(
        repo.removeMember(userId: amina, teamId: finalYear, memberId: karim),
        throwsA(_apiError(ApiErrorKind.network)),
      );
      expect(store.findMembership(finalYear, karim), isNotNull);
    });
  });

  group('getInvite', () {
    test('an Admin gets the code', () async {
      final invite = await repo.getInvite(userId: amina, teamId: finalYear);
      expect(invite.teamId, finalYear);
      expect(invite.code, demoFinalYearInviteCode);
    });

    test('a Manager and a Member are forbidden', () async {
      await expectLater(
        repo.getInvite(userId: amina, teamId: cafe),
        throwsA(_apiError(ApiErrorKind.forbidden)),
      );
      await expectLater(
        repo.getInvite(userId: amina, teamId: cleanup),
        throwsA(_apiError(ApiErrorKind.forbidden)),
      );
    });

    test('a stranger gets notFound', () async {
      await expectLater(
        repo.getInvite(userId: amina, teamId: oran),
        throwsA(_apiError(ApiErrorKind.notFound)),
      );
    });

    test('the code works for somebody else', () async {
      final invite = await repo.getInvite(userId: amina, teamId: finalYear);
      final joined = await repo.joinTeam(userId: omar, inviteCode: invite.code);
      expect(joined.id, finalYear);
    });
  });

  group('updateTeam', () {
    test('an Admin renames the team and changes its purpose', () async {
      clock.advance(const Duration(minutes: 5));
      final team = await repo.updateTeam(
        userId: amina,
        teamId: finalYear,
        name: '  Capstone  ',
        purpose: TeamPurpose.other,
      );
      expect(team.name, 'Capstone');
      expect(team.purpose, TeamPurpose.other);
      expect(store.findTeam(finalYear)!.updatedAt, clock.now());
      final read = await repo.getTeam(userId: sara, teamId: finalYear);
      expect(read.name, 'Capstone');
      expect(read.team.createdAt, world.teams.finalYearProject.createdAt);
    });

    test('rejects a bad name and changes nothing', () async {
      for (final name in <String>['', '   ', 'a' * 81]) {
        await expectLater(
          repo.updateTeam(
            userId: amina,
            teamId: finalYear,
            name: name,
            purpose: TeamPurpose.other,
          ),
          throwsA(_apiError(ApiErrorKind.validation)),
        );
      }
      expect(store.findTeam(finalYear)!.name, 'Final-year project');
    });

    test('a Manager is forbidden, even with a bad name', () async {
      await expectLater(
        repo.updateTeam(
          userId: amina,
          teamId: cafe,
          name: '',
          purpose: TeamPurpose.other,
        ),
        throwsA(_apiError(ApiErrorKind.forbidden)),
      );
    });

    test('a stranger gets notFound', () async {
      await expectLater(
        repo.updateTeam(
          userId: amina,
          teamId: oran,
          name: 'Mine now',
          purpose: TeamPurpose.other,
        ),
        throwsA(_apiError(ApiErrorKind.notFound)),
      );
      expect(store.findTeam(oran)!.name, 'Volunteers Oran');
    });

    test('a failed call changes nothing', () async {
      controls.failNext();
      await expectLater(
        repo.updateTeam(
          userId: amina,
          teamId: finalYear,
          name: 'Capstone',
          purpose: TeamPurpose.other,
        ),
        throwsA(_apiError(ApiErrorKind.network)),
      );
      expect(store.findTeam(finalYear)!.name, 'Final-year project');
    });
  });

  group('account switching', () {
    test('the same repository gives each person only their own view', () async {
      final asAmina = await repo.listMyTeams(userId: amina);
      final asOmar = await repo.listMyTeams(userId: omar);
      final asNadir = await repo.listMyTeams(userId: nadir);
      expect(asAmina, hasLength(4));
      expect(asOmar, isEmpty);
      expect(asNadir, hasLength(3));
      await expectLater(
        repo.getTeam(userId: omar, teamId: finalYear),
        throwsA(_apiError(ApiErrorKind.notFound)),
      );
    });
  });

  group('dependencies', () {
    test(
      'the default repository is TeamCachedRepo and mockControls selects mock',
      () async {
        final defaultDeps = AppDependencies();
        addTearDown(defaultDeps.dispose);
        expect(defaultDeps.teamRepository, isA<TeamCachedRepo>());

        final deps = AppDependencies(mockControls: MockControls.instant());
        addTearDown(deps.dispose);
        final repository = deps.teamRepository;
        expect(repository, isA<MockTeamRepository>());
        final aminaId = deps.mockStore
            .findUserByEmail('amina@tandem.example')!
            .id;
        final teams = await repository.listMyTeams(userId: aminaId);
        expect(teams, hasLength(4));
      },
    );
  });
}

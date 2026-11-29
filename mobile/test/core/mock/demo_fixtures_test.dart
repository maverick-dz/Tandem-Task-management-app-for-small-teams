import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/domain/constraints/neon_constraints.dart';
import 'package:tandem/core/domain/enums/notification_type.dart';
import 'package:tandem/core/domain/validation/field_validators.dart';
import 'package:tandem/core/mock/fixtures/demo_fixtures.dart';
import 'package:tandem/core/mock/fixtures/demo_users.dart';
import 'package:tandem/core/mock/mock_clock.dart';
import 'package:tandem/core/mock/mock_ids.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/core/mock/records/team_record.dart';
import 'package:tandem/core/mock/records/user_record.dart';
import 'package:tandem/core/permissions/role.dart';

void main() {
  late ManualMockClock clock;
  late MockStore store;
  late DemoWorld world;

  setUp(() {
    clock = ManualMockClock(DateTime.utc(2026, 11, 28, 12));
    store = MockStore(clock: clock, ids: MockIdGenerator());
    world = seedDemoFixtures(store);
  });

  Role? roleOf(UserRecord user, TeamRecord team) =>
      store.findMembership(team.id, user.id)?.role;

  group('users', () {
    test('every user satisfies the Neon name and email constraints', () {
      for (final user in world.users.all) {
        expect(validateFullName(user.fullName), isNull, reason: user.fullName);
        expect(validateEmail(user.email), isNull, reason: user.email);
        expect(user.isActive, isTrue);
      }
    });

    test('emails are unique ignoring case and use a reserved domain', () {
      final emails = world.users.all.map((u) => normalizeEmail(u.email));
      expect(emails.toSet(), hasLength(world.users.all.length));
      for (final email in emails) {
        expect(email.endsWith('@tandem.example'), isTrue);
      }
    });

    test('the demo password is long enough and shared', () {
      expect(demoPassword.length, greaterThanOrEqualTo(passwordMinLength));
      for (final user in world.users.all) {
        expect(user.password, demoPassword);
      }
    });

    test('two accounts have Arabic or mixed names for RTL checks', () {
      expect(world.users.nadir.fullName, 'نذير بوزيد');
      expect(world.users.ines.fullName, contains('Hamdi'));
    });
  });

  group('teams', () {
    test('names and invite codes satisfy the Neon constraints', () {
      for (final team in world.teams.all) {
        expect(validateTeamName(team.name), isNull, reason: team.name);
        expect(inviteCodePattern.hasMatch(team.inviteCode), isTrue);
      }
      final codes = world.teams.all.map((t) => t.inviteCode).toSet();
      expect(codes, hasLength(world.teams.all.length));
    });

    test('the two documented codes belong to the right teams', () {
      expect(world.teams.finalYearProject.inviteCode, 'QX47MP');
      expect(world.teams.volunteersOran.inviteCode, 'HT6NQ2');
      expect(
        store.findTeamByInviteCode('ht6-nq2')!.id,
        world.teams.volunteersOran.id,
      );
      expect(
        store.findTeamByInviteCode('qx47mp')!.id,
        world.teams.finalYearProject.id,
      );
    });

    test('Amina has the roles the demo needs', () {
      final amina = world.users.amina;
      final t = world.teams;
      expect(roleOf(amina, t.finalYearProject), Role.admin);
      expect(roleOf(amina, t.cafeAtlas), Role.manager);
      expect(roleOf(amina, t.neighbourhoodCleanup), Role.member);
      expect(roleOf(amina, t.studyGroup), Role.admin);
      expect(roleOf(amina, t.volunteersOran), isNull);
    });

    test('last-Admin team has one Admin, the study group has two', () {
      expect(store.adminCount(world.teams.finalYearProject.id), 1);
      expect(store.adminCount(world.teams.studyGroup.id), 2);
    });

    test('every team has an Admin and only active, real members', () {
      for (final team in world.teams.all) {
        expect(store.adminCount(team.id), greaterThanOrEqualTo(1));
        for (final membership in store.membersOf(team.id)) {
          expect(store.findUser(membership.userId), isNotNull);
        }
      }
    });

    test(
      'Amina\'s teams are ordered by join date, the sole-Admin team first',
      () {
        final ids = store.teamsOf(world.users.amina.id).map((e) => e.team.id);
        expect(ids.toList(), <String>[
          world.teams.finalYearProject.id,
          world.teams.cafeAtlas.id,
          world.teams.neighbourhoodCleanup.id,
          world.teams.studyGroup.id,
        ]);
      },
    );

    test('no join date lies in the future', () {
      for (final team in world.teams.all) {
        for (final m in store.membersOf(team.id)) {
          expect(m.joinedAt.isAfter(clock.now()), isFalse);
        }
      }
    });

    test('Nadir is a plain member everywhere', () {
      final memberships = store.teamsOf(world.users.nadir.id);
      expect(memberships, isNotEmpty);
      for (final entry in memberships) {
        expect(entry.membership.role, Role.member);
      }
    });

    test('Omar has no teams and no alerts', () {
      expect(store.teamsOf(world.users.omar.id), isEmpty);
      expect(store.notificationsOf(world.users.omar.id), isEmpty);
    });

    test('archived and deleted teams stay out of every view', () {
      final archived = store.createTeam(
        name: 'Archived team',
        createdBy: world.users.amina.id,
      );
      final deleted = store.createTeam(
        name: 'Deleted team',
        createdBy: world.users.amina.id,
      );
      store
        ..archiveTeam(archived.id)
        ..deleteTeam(deleted.id);
      final ids = store.teamsOf(world.users.amina.id).map((e) => e.team.id);
      expect(ids, isNot(contains(archived.id)));
      expect(ids, isNot(contains(deleted.id)));
      expect(store.findTeamByInviteCode(archived.inviteCode), isNull);
      expect(store.findTeamByInviteCode(deleted.inviteCode), isNull);
    });

    test('invalid code samples find nothing', () {
      for (final code in <String>['AB10OI', 'ABCDE', 'ZZZZZZ', '']) {
        expect(store.findTeamByInviteCode(code), isNull, reason: code);
      }
    });
  });

  group('Amina\'s alerts', () {
    test('there are eight, newest first', () {
      final alerts = store.notificationsOf(world.users.amina.id);
      expect(alerts, hasLength(8));
      for (var i = 1; i < alerts.length; i++) {
        expect(alerts[i - 1].createdAt.isBefore(alerts[i].createdAt), isFalse);
      }
    });

    test('they cover all six notification types', () {
      final types = store
          .notificationsOf(world.users.amina.id)
          .map((n) => n.type)
          .toSet();
      expect(types, NotificationType.values.toSet());
    });

    test('they mix read and unread', () {
      final alerts = store.notificationsOf(world.users.amina.id);
      expect(alerts.any((n) => n.readAt == null), isTrue);
      expect(alerts.any((n) => n.readAt != null), isTrue);
    });

    test('they include the edge cases the screen must handle', () {
      final alerts = store.notificationsOf(world.users.amina.id);
      expect(alerts.any((n) => n.actorId == null), isTrue);
      expect(alerts.any((n) => n.taskId == null), isTrue);
      expect(
        alerts.any(
          (n) =>
              n.type == NotificationType.weeklySummary &&
              n.actorId == null &&
              n.taskId == null,
        ),
        isTrue,
      );
      final weekAgo = clock.now().subtract(const Duration(days: 7));
      expect(alerts.any((n) => n.createdAt.isBefore(weekAgo)), isTrue);
    });
  });

  group('references', () {
    test('every alert points at an existing team, actor and owner', () {
      for (final user in world.users.all) {
        for (final alert in store.notificationsOf(user.id)) {
          expect(alert.userId, user.id);
          if (alert.teamId != null) {
            expect(store.findTeam(alert.teamId!), isNotNull);
          }
          if (alert.actorId != null) {
            expect(store.findUser(alert.actorId!), isNotNull);
          }
          expect(alert.createdAt.isAfter(clock.now()), isFalse);
        }
      }
    });
  });

  group('determinism', () {
    test('the same seed and clock give the same ids', () {
      final otherStore = MockStore(clock: clock, ids: MockIdGenerator());
      final other = seedDemoFixtures(otherStore);
      expect(other.users.amina.id, world.users.amina.id);
      expect(other.teams.finalYearProject.id, world.teams.finalYearProject.id);
    });
  });
}

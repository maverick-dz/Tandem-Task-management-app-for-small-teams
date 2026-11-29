import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/domain/constraints/neon_constraints.dart';
import 'package:tandem/core/domain/enums/notification_type.dart';
import 'package:tandem/core/domain/enums/team_purpose.dart';
import 'package:tandem/core/mock/mock_clock.dart';
import 'package:tandem/core/mock/mock_errors.dart';
import 'package:tandem/core/mock/mock_ids.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/core/mock/records/team_record.dart';
import 'package:tandem/core/mock/records/user_record.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/permissions/role.dart';

Matcher _apiError(ApiErrorKind kind, {String? code}) => isA<ApiError>()
    .having((e) => e.kind, 'kind', kind)
    .having((e) => e.code, 'code', code == null ? anything : equals(code));

void main() {
  late ManualMockClock clock;
  late MockStore store;
  late UserRecord amina;
  late UserRecord sara;
  late UserRecord yacine;

  setUp(() {
    clock = ManualMockClock(DateTime.utc(2026, 11, 1, 9));
    store = MockStore(clock: clock, ids: MockIdGenerator());
    amina = store.addUser(
      fullName: 'Amina',
      email: 'amina@tandem.example',
      password: 'demo-password',
    );
    sara = store.addUser(
      fullName: 'Sara',
      email: 'sara@tandem.example',
      password: 'demo-password',
    );
    yacine = store.addUser(
      fullName: 'Yacine',
      email: 'yacine@tandem.example',
      password: 'demo-password',
    );
  });

  TeamRecord newTeam({String name = 'Final-year project'}) =>
      store.createTeam(name: name, createdBy: amina.id);

  group('users', () {
    test('trims name and email and gets an id and a creation time', () {
      final user = store.addUser(
        fullName: '  Lina  ',
        email: '  lina@tandem.example ',
        password: 'demo-password',
      );
      expect(user.fullName, 'Lina');
      expect(user.email, 'lina@tandem.example');
      expect(user.id, isNotEmpty);
      expect(user.createdAt, clock.now());
      expect(user.isActive, isTrue);
    });

    test('rejects a bad name, email or language', () {
      expect(
        () => store.addUser(
          fullName: 'A',
          email: 'a@tandem.example',
          password: 'demo-password',
        ),
        throwsA(_apiError(ApiErrorKind.validation)),
      );
      expect(
        () => store.addUser(
          fullName: 'Ali',
          email: 'not-an-email',
          password: 'demo-password',
        ),
        throwsA(_apiError(ApiErrorKind.validation)),
      );
      expect(
        () => store.addUser(
          fullName: 'Ali',
          email: 'ali@tandem.example',
          password: 'demo-password',
          language: 'de',
        ),
        throwsA(_apiError(ApiErrorKind.validation)),
      );
    });

    test('a duplicate email is taken, in any letter case', () {
      expect(
        () => store.addUser(
          fullName: 'Other Amina',
          email: 'AMINA@Tandem.Example',
          password: 'demo-password',
        ),
        throwsA(_apiError(ApiErrorKind.emailTaken, code: codeEmailTaken)),
      );
    });

    test('a soft-deleted user still blocks the email', () {
      store.deleteUser(yacine.id);
      expect(
        () => store.addUser(
          fullName: 'Yacine Two',
          email: 'yacine@tandem.example',
          password: 'demo-password',
        ),
        throwsA(_apiError(ApiErrorKind.emailTaken)),
      );
      expect(store.findUser(yacine.id)!.isActive, isFalse);
    });

    test('findUserByEmail ignores case and spaces around', () {
      expect(store.findUserByEmail(' SARA@tandem.example ')!.id, sara.id);
      expect(store.findUserByEmail('nobody@tandem.example'), isNull);
    });

    test('setPassword changes the demo credential', () {
      store.setPassword(amina.id, 'new-password-1');
      expect(store.findUser(amina.id)!.password, 'new-password-1');
      expect(() => store.setPassword('missing', 'x'), throwsA(isA<ApiError>()));
    });
  });

  group('teams', () {
    test('the creator becomes the only Admin', () {
      final team = newTeam();
      final membership = store.findMembership(team.id, amina.id)!;
      expect(membership.role, Role.admin);
      expect(store.adminCount(team.id), 1);
      expect(store.memberCount(team.id), 1);
      expect(team.purpose, TeamPurpose.other);
    });

    test('trims the name and rejects bad names', () {
      expect(newTeam(name: '  Café Atlas  ').name, 'Café Atlas');
      expect(
        () => store.createTeam(name: '   ', createdBy: amina.id),
        throwsA(_apiError(ApiErrorKind.validation)),
      );
      expect(
        () => store.createTeam(name: 'a' * 81, createdBy: amina.id),
        throwsA(_apiError(ApiErrorKind.validation)),
      );
    });

    test('an unknown or deleted creator is not found', () {
      expect(
        () => store.createTeam(name: 'Team', createdBy: 'missing'),
        throwsA(_apiError(ApiErrorKind.notFound)),
      );
      store.deleteUser(yacine.id);
      expect(
        () => store.createTeam(name: 'Team', createdBy: yacine.id),
        throwsA(_apiError(ApiErrorKind.notFound)),
      );
    });

    test('generated invite codes are valid and unique', () {
      final codes = <String>{};
      for (var i = 0; i < 100; i++) {
        final team = newTeam(name: 'Team $i');
        expect(inviteCodePattern.hasMatch(team.inviteCode), isTrue);
        expect(codes.add(team.inviteCode), isTrue);
      }
    });

    test('a given invite code is accepted once, and must be valid', () {
      final team = store.createTeam(
        name: 'Final-year project',
        createdBy: amina.id,
        inviteCode: 'QX47MP',
      );
      expect(team.inviteCode, 'QX47MP');
      expect(
        () => store.createTeam(
          name: 'Other',
          createdBy: amina.id,
          inviteCode: 'QX47MP',
        ),
        throwsA(_apiError(ApiErrorKind.validation)),
      );
      expect(
        () => store.createTeam(
          name: 'Other',
          createdBy: amina.id,
          inviteCode: 'AB10OI',
        ),
        throwsA(_apiError(ApiErrorKind.validation)),
      );
    });

    test('a deleted team keeps its invite code reserved', () {
      final team = store.createTeam(
        name: 'Old',
        createdBy: amina.id,
        inviteCode: 'HT6NQ2',
      );
      store.deleteTeam(team.id);
      expect(
        () => store.createTeam(
          name: 'New',
          createdBy: amina.id,
          inviteCode: 'HT6NQ2',
        ),
        throwsA(_apiError(ApiErrorKind.validation)),
      );
    });

    test('findTeamByInviteCode normalizes and hides deleted and archived', () {
      final team = store.createTeam(
        name: 'Volunteers Oran',
        createdBy: sara.id,
        inviteCode: 'HT6NQ2',
      );
      expect(store.findTeamByInviteCode('ht6-nq2')!.id, team.id);
      expect(store.findTeamByInviteCode(' HT6 NQ2 ')!.id, team.id);
      expect(store.findTeamByInviteCode('ZZZZZZ'), isNull);
      store.archiveTeam(team.id);
      expect(store.findTeamByInviteCode('HT6NQ2'), isNull);
      expect(store.findTeam(team.id), isNull);
    });

    test('updateTeam renames, sets updated_at and validates', () {
      final team = newTeam();
      clock.advance(const Duration(hours: 1));
      store.updateTeam(
        team.id,
        name: ' Renamed ',
        purpose: TeamPurpose.smallBusiness,
      );
      expect(team.name, 'Renamed');
      expect(team.purpose, TeamPurpose.smallBusiness);
      expect(team.updatedAt, clock.now());
      expect(team.createdAt, isNot(clock.now()));
      expect(
        () => store.updateTeam(team.id, name: '', purpose: TeamPurpose.other),
        throwsA(_apiError(ApiErrorKind.validation)),
      );
      store.deleteTeam(team.id);
      expect(
        () => store.updateTeam(team.id, name: 'X', purpose: TeamPurpose.other),
        throwsA(_apiError(ApiErrorKind.notFound)),
      );
    });
  });

  group('teamsOf', () {
    test('is ordered by joined_at, oldest first', () {
      final late = store.createTeam(
        name: 'Late',
        createdBy: amina.id,
        createdAt: DateTime.utc(2026, 11, 1, 11),
      );
      final early = store.createTeam(
        name: 'Early',
        createdBy: amina.id,
        createdAt: DateTime.utc(2026, 11, 1, 9),
      );
      final names = store.teamsOf(amina.id).map((e) => e.team.id).toList();
      expect(names, <String>[early.id, late.id]);
    });

    test('hides deleted and archived teams and other people\'s teams', () {
      final kept = newTeam(name: 'Kept');
      final archived = newTeam(name: 'Archived');
      final deleted = newTeam(name: 'Deleted');
      store.createTeam(name: 'Sara only', createdBy: sara.id);
      store
        ..archiveTeam(archived.id)
        ..deleteTeam(deleted.id);
      final ids = store.teamsOf(amina.id).map((e) => e.team.id).toList();
      expect(ids, <String>[kept.id]);
    });
  });

  group('members', () {
    test('addMember adds a member and rejects a second time', () {
      final team = newTeam();
      final membership = store.addMember(team.id, sara.id);
      expect(membership.role, Role.member);
      expect(membership.joinedAt, clock.now());
      expect(
        () => store.addMember(team.id, sara.id),
        throwsA(_apiError(ApiErrorKind.validation, code: codeAlreadyMember)),
      );
    });

    test('addMember needs a reachable team and an active user', () {
      final team = newTeam();
      expect(
        () => store.addMember('missing', sara.id),
        throwsA(_apiError(ApiErrorKind.notFound)),
      );
      expect(
        () => store.addMember(team.id, 'missing'),
        throwsA(_apiError(ApiErrorKind.notFound)),
      );
      store.deleteUser(sara.id);
      expect(
        () => store.addMember(team.id, sara.id),
        throwsA(_apiError(ApiErrorKind.notFound)),
      );
    });

    test('membersOf excludes soft-deleted users', () {
      final team = newTeam();
      store
        ..addMember(team.id, sara.id)
        ..addMember(team.id, yacine.id)
        ..deleteUser(yacine.id);
      final ids = store.membersOf(team.id).map((m) => m.userId).toSet();
      expect(ids, <String>{amina.id, sara.id});
      expect(store.memberCount(team.id), 2);
    });
  });

  group('changeRole', () {
    test('promotes and demotes members', () {
      final team = newTeam();
      store.addMember(team.id, sara.id);
      store.changeRole(team.id, sara.id, Role.manager);
      expect(store.findMembership(team.id, sara.id)!.role, Role.manager);
      store.changeRole(team.id, sara.id, Role.member);
      expect(store.findMembership(team.id, sara.id)!.role, Role.member);
    });

    test('the same role is a no-op, even for the last Admin', () {
      final team = newTeam();
      final result = store.changeRole(team.id, amina.id, Role.admin);
      expect(result.role, Role.admin);
    });

    test('the last Admin cannot be demoted', () {
      final team = newTeam();
      store.addMember(team.id, sara.id);
      expect(
        () => store.changeRole(team.id, amina.id, Role.member),
        throwsA(
          isA<ApiError>()
              .having((e) => e.kind, 'kind', ApiErrorKind.lastAdmin)
              .having((e) => e.code, 'code', codeLastAdmin)
              .having((e) => e.statusCode, 'status', 409)
              .having((e) => e.detail['team_ids'], 'team_ids', <String>[
                team.id,
              ]),
        ),
      );
      expect(store.findMembership(team.id, amina.id)!.role, Role.admin);
      expect(store.adminCount(team.id), 1);
    });

    test('an Admin can be demoted when another Admin remains', () {
      final team = newTeam();
      store.addMember(team.id, sara.id, role: Role.admin);
      store.changeRole(team.id, amina.id, Role.manager);
      expect(store.adminCount(team.id), 1);
      expect(store.findMembership(team.id, sara.id)!.role, Role.admin);
    });

    test('a soft-deleted Admin does not count', () {
      final team = newTeam();
      store
        ..addMember(team.id, sara.id, role: Role.admin)
        ..deleteUser(sara.id);
      expect(store.adminCount(team.id), 1);
      expect(
        () => store.changeRole(team.id, amina.id, Role.member),
        throwsA(_apiError(ApiErrorKind.lastAdmin)),
      );
    });

    test('a missing member or team is not found', () {
      final team = newTeam();
      expect(
        () => store.changeRole(team.id, sara.id, Role.manager),
        throwsA(_apiError(ApiErrorKind.notFound)),
      );
      expect(
        () => store.changeRole('missing', amina.id, Role.manager),
        throwsA(_apiError(ApiErrorKind.notFound)),
      );
    });
  });

  group('removeMember', () {
    test('removes only that membership', () {
      final team = newTeam();
      final other = store.createTeam(name: 'Other', createdBy: sara.id);
      store
        ..addMember(team.id, sara.id)
        ..addMember(team.id, yacine.id)
        ..addMember(other.id, yacine.id)
        ..removeMember(team.id, yacine.id);
      expect(store.findMembership(team.id, yacine.id), isNull);
      expect(store.findMembership(team.id, sara.id), isNotNull);
      expect(store.findMembership(team.id, amina.id), isNotNull);
      expect(store.findMembership(other.id, yacine.id), isNotNull);
      expect(store.findUser(yacine.id)!.isActive, isTrue);
    });

    test('the last Admin cannot be removed', () {
      final team = newTeam();
      store.addMember(team.id, sara.id);
      expect(
        () => store.removeMember(team.id, amina.id),
        throwsA(_apiError(ApiErrorKind.lastAdmin, code: codeLastAdmin)),
      );
      expect(store.findMembership(team.id, amina.id), isNotNull);
    });

    test('an Admin can be removed when another Admin remains', () {
      final team = newTeam();
      store
        ..addMember(team.id, sara.id, role: Role.admin)
        ..removeMember(team.id, amina.id);
      expect(store.findMembership(team.id, amina.id), isNull);
      expect(store.adminCount(team.id), 1);
    });

    test('a missing membership is not found', () {
      final team = newTeam();
      expect(
        () => store.removeMember(team.id, sara.id),
        throwsA(_apiError(ApiErrorKind.notFound)),
      );
    });

    test('removing a member keeps their alerts', () {
      final team = newTeam();
      store.addMember(team.id, sara.id);
      store.addNotification(
        userId: sara.id,
        type: NotificationType.taskAssigned,
        teamId: team.id,
      );
      store.removeMember(team.id, sara.id);
      expect(store.notificationsOf(sara.id), hasLength(1));
    });
  });

  group('notifications', () {
    test('are sorted newest first, ties broken by id descending', () {
      final a = store.addNotification(
        userId: amina.id,
        type: NotificationType.taskAssigned,
        createdAt: DateTime.utc(2026, 11, 1, 8),
      );
      final b = store.addNotification(
        userId: amina.id,
        type: NotificationType.taskReminder,
        createdAt: DateTime.utc(2026, 11, 1, 10),
      );
      final c = store.addNotification(
        userId: amina.id,
        type: NotificationType.taskOverdue,
        createdAt: DateTime.utc(2026, 11, 1, 10),
      );
      final ids = store.notificationsOf(amina.id).map((n) => n.id).toList();
      final tied = <String>[b.id, c.id]..sort((x, y) => y.compareTo(x));
      expect(ids, <String>[...tied, a.id]);
    });

    test('only the owner sees them', () {
      store.addNotification(
        userId: sara.id,
        type: NotificationType.taskAssigned,
      );
      expect(store.notificationsOf(amina.id), isEmpty);
      expect(store.notificationsOf(sara.id), hasLength(1));
    });

    test('markRead sets read_at once and is idempotent', () {
      final alert = store.addNotification(
        userId: amina.id,
        type: NotificationType.taskAssigned,
      );
      expect(alert.readAt, isNull);
      store.markRead(amina.id, alert.id);
      final firstRead = alert.readAt;
      expect(firstRead, clock.now());
      clock.advance(const Duration(hours: 1));
      store.markRead(amina.id, alert.id);
      expect(alert.readAt, firstRead);
    });

    test('markRead of another person\'s or a missing alert is not found', () {
      final alert = store.addNotification(
        userId: sara.id,
        type: NotificationType.taskAssigned,
      );
      expect(
        () => store.markRead(amina.id, alert.id),
        throwsA(_apiError(ApiErrorKind.notFound)),
      );
      expect(alert.readAt, isNull);
      expect(
        () => store.markRead(amina.id, 'missing'),
        throwsA(_apiError(ApiErrorKind.notFound)),
      );
    });

    test('markAllRead reads only that person\'s unread alerts', () {
      store.addNotification(
        userId: amina.id,
        type: NotificationType.taskAssigned,
      );
      store.addNotification(
        userId: amina.id,
        type: NotificationType.taskOverdue,
      );
      final saras = store.addNotification(
        userId: sara.id,
        type: NotificationType.taskAssigned,
      );
      store.markAllRead(amina.id);
      expect(
        store.notificationsOf(amina.id).every((n) => n.readAt != null),
        isTrue,
      );
      expect(saras.readAt, isNull);
    });

    test('alerts can have no team, task or actor', () {
      final alert = store.addNotification(
        userId: amina.id,
        type: NotificationType.weeklySummary,
      );
      expect(alert.teamId, isNull);
      expect(alert.taskId, isNull);
      expect(alert.actorId, isNull);
    });

    test('an unknown recipient is not found', () {
      expect(
        () => store.addNotification(
          userId: 'missing',
          type: NotificationType.taskAssigned,
        ),
        throwsA(_apiError(ApiErrorKind.notFound)),
      );
    });

    test('recordMemberJoined tells every Admin except the joiner', () {
      final team = newTeam();
      store
        ..addMember(team.id, sara.id, role: Role.admin)
        ..addMember(team.id, yacine.id);
      final created = store.recordMemberJoined(team.id, yacine.id);
      expect(created.map((n) => n.userId).toSet(), <String>{amina.id, sara.id});
      for (final n in created) {
        expect(n.type, NotificationType.memberJoined);
        expect(n.teamId, team.id);
        expect(n.actorId, yacine.id);
      }
      expect(store.notificationsOf(yacine.id), isEmpty);
    });

    test('recordMemberJoined skips an Admin who is the joiner', () {
      final team = newTeam();
      expect(store.recordMemberJoined(team.id, amina.id), isEmpty);
    });
  });

  group('password resets', () {
    test('a request expires after 30 minutes', () {
      final reset = store.createPasswordReset(amina.id);
      expect(reset.expiresAt, clock.now().add(MockStore.passwordResetLifetime));
      expect(reset.isExpiredAt(clock.now()), isFalse);
      expect(
        reset.isExpiredAt(clock.now().add(const Duration(minutes: 29))),
        isFalse,
      );
      expect(
        reset.isExpiredAt(clock.now().add(const Duration(minutes: 30))),
        isTrue,
      );
    });

    test('the latest request wins', () {
      final first = store.createPasswordReset(amina.id);
      clock.advance(const Duration(minutes: 5));
      final second = store.createPasswordReset(amina.id);
      expect(store.latestPasswordReset(amina.id)!.id, second.id);
      expect(first.id, isNot(second.id));
      expect(store.latestPasswordReset(sara.id), isNull);
    });

    test('marking used is kept and idempotent', () {
      final reset = store.createPasswordReset(amina.id);
      expect(reset.isUsed, isFalse);
      store.markPasswordResetUsed(reset.id);
      final usedAt = reset.usedAt;
      expect(reset.isUsed, isTrue);
      clock.advance(const Duration(minutes: 1));
      store.markPasswordResetUsed(reset.id);
      expect(reset.usedAt, usedAt);
    });

    test('an unknown user or request is not found', () {
      expect(
        () => store.createPasswordReset('missing'),
        throwsA(_apiError(ApiErrorKind.notFound)),
      );
      expect(
        () => store.markPasswordResetUsed('missing'),
        throwsA(_apiError(ApiErrorKind.notFound)),
      );
    });
  });
}

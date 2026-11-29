import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/domain/enums/notification_type.dart';
import 'package:tandem/core/domain/enums/team_purpose.dart';
import 'package:tandem/core/domain/models/alert_view_model.dart';
import 'package:tandem/core/domain/models/team_invite_model.dart';
import 'package:tandem/core/domain/models/team_member_view_model.dart';
import 'package:tandem/core/domain/models/team_model.dart';
import 'package:tandem/core/domain/models/team_with_role_model.dart';
import 'package:tandem/core/permissions/role.dart';

final DateTime _t0 = DateTime.utc(2026, 11, 1, 10);

Team _team({String name = 'Final-year project'}) => Team(
  id: 'team-1',
  name: name,
  purpose: TeamPurpose.studentProject,
  createdAt: _t0,
);

TeamMemberView _member({
  String fullName = 'Amina',
  Role role = Role.admin,
  bool isCurrentUser = true,
  bool isLastAdmin = false,
}) => TeamMemberView(
  userId: 'user-1',
  fullName: fullName,
  role: role,
  joinedAt: _t0,
  isCurrentUser: isCurrentUser,
  isLastAdmin: isLastAdmin,
);

void main() {
  group('Team', () {
    test('equal values are equal and share a hash code', () {
      expect(_team(), _team());
      expect(_team().hashCode, _team().hashCode);
      expect(_team(), isNot(_team(name: 'Other')));
    });

    test('copyWith changes only name and purpose', () {
      final copy = _team().copyWith(
        name: 'Renamed',
        purpose: TeamPurpose.smallBusiness,
      );
      expect(copy.name, 'Renamed');
      expect(copy.purpose, TeamPurpose.smallBusiness);
      expect(copy.id, 'team-1');
      expect(copy.createdAt, _t0);
    });
  });

  group('TeamWithRole', () {
    test('exposes the id and name of its team', () {
      final value = TeamWithRole(
        team: _team(),
        role: Role.admin,
        memberCount: 3,
      );
      expect(value.id, 'team-1');
      expect(value.name, 'Final-year project');
    });

    test('equality and copyWith', () {
      final a = TeamWithRole(team: _team(), role: Role.admin, memberCount: 3);
      final b = TeamWithRole(team: _team(), role: Role.admin, memberCount: 3);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a.copyWith(role: Role.member), isNot(a));
      expect(a.copyWith(memberCount: 4).memberCount, 4);
    });

    test('a negative member count is rejected in debug builds', () {
      expect(
        () => TeamWithRole(team: _team(), role: Role.member, memberCount: -1),
        throwsA(isA<AssertionError>()),
      );
    });
  });

  group('TeamMemberView', () {
    test('equality covers every field', () {
      expect(_member(), _member());
      expect(_member().hashCode, _member().hashCode);
      expect(_member(), isNot(_member(role: Role.manager)));
      expect(_member(), isNot(_member(isCurrentUser: false)));
      expect(_member(), isNot(_member(fullName: 'Sara')));
    });

    test('the last Admin must be an Admin', () {
      expect(_member(isLastAdmin: true).isLastAdmin, isTrue);
      expect(
        () => _member(role: Role.manager, isLastAdmin: true),
        throwsA(isA<AssertionError>()),
      );
    });

    test('initial is the first character, also for Arabic and emoji', () {
      expect(_member(fullName: 'Amina').initial, 'A');
      expect(_member(fullName: '  sara').initial, 's');
      expect(_member(fullName: 'أمينة').initial, 'أ');
      expect(_member(fullName: '😀 Smile').initial, '😀');
    });

    test('initial is ? for a blank name', () {
      expect(_member(fullName: '   ').initial, '?');
    });
  });

  group('TeamInvite', () {
    test('equality', () {
      expect(
        const TeamInvite(teamId: 't', code: 'QX47MP'),
        const TeamInvite(teamId: 't', code: 'QX47MP'),
      );
      expect(
        const TeamInvite(teamId: 't', code: 'QX47MP'),
        isNot(const TeamInvite(teamId: 't', code: 'HT6NQ2')),
      );
    });
  });

  group('AlertView', () {
    AlertView alert({DateTime? readAt}) => AlertView(
      id: 'a1',
      type: NotificationType.taskAssigned,
      createdAt: _t0,
      readAt: readAt,
      teamId: 'team-1',
      teamName: 'Final-year project',
      taskId: 'task-1',
      actorName: 'Sara',
    );

    test('is unread until readAt is set', () {
      expect(alert().isRead, isFalse);
      expect(alert(readAt: _t0).isRead, isTrue);
    });

    test('equality covers every field', () {
      expect(alert(), alert());
      expect(alert().hashCode, alert().hashCode);
      expect(alert(), isNot(alert(readAt: _t0)));
    });

    test('team, task and actor can all be missing', () {
      final bare = AlertView(
        id: 'a2',
        type: NotificationType.weeklySummary,
        createdAt: _t0,
      );
      expect(bare.teamId, isNull);
      expect(bare.teamName, isNull);
      expect(bare.taskId, isNull);
      expect(bare.actorName, isNull);
      expect(bare.isRead, isFalse);
    });
  });
}

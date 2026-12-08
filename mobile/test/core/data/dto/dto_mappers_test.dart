import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/data/dto/device_dto.dart';
import 'package:tandem/core/data/dto/notification_dto.dart';
import 'package:tandem/core/data/dto/task_assignee_dto.dart';
import 'package:tandem/core/data/dto/task_dto.dart';
import 'package:tandem/core/data/dto/team_dto.dart';
import 'package:tandem/core/data/dto/team_member_dto.dart';
import 'package:tandem/core/data/dto/user_dto.dart';
import 'package:tandem/core/domain/enums/notification_type.dart';
import 'package:tandem/core/domain/enums/reminder_offset.dart';
import 'package:tandem/core/domain/enums/task_status.dart';
import 'package:tandem/core/domain/enums/team_purpose.dart';
import 'package:tandem/core/permissions/role.dart';

void main() {
  group('UserDto', () {
    test(
      'maps device language to followPhoneLanguage and null AppLanguage',
      () {
        final dto = UserDto.fromJson(<String, dynamic>{
          'id': 'u1',
          'full_name': '  Amina Benali  ',
          'email': 'amina@example.com',
          'language': 'device',
          'created_at': '2026-01-01T12:00:00+01:00',
        });

        expect(dto.fullName, 'Amina Benali');
        expect(dto.language, 'device');
        expect(dto.followPhoneLanguage, isTrue);
        expect(dto.appLanguage, isNull);
        expect(dto.createdAt, DateTime.utc(2026, 1, 1, 11));
        expect(dto.createdAt!.isUtc, isTrue);

        final domain = dto.toDomain();
        expect(domain.id, 'u1');
        expect(domain.language, 'device');
        expect(domain.consentVersion, isNull);
      },
    );

    test('handles null fields and unknown enum values defensively', () {
      final dto = UserDto.fromJson(<String, dynamic>{
        'id': 'u2',
        'full_name': 'Samir',
        'email': 'samir@example.com',
        'language': 'unknown_lang',
        'default_reminder': 'every_month',
        'notify_assigned': null,
        'consent': <String, dynamic>{
          'policy_version': 'v2',
          'accepted_at': '2026-02-01T00:00:00Z',
        },
      });

      expect(dto.language, 'device');
      expect(dto.followPhoneLanguage, isTrue);
      expect(dto.defaultReminder, ReminderOffset.oneDayBefore);
      expect(dto.notifyAssigned, isTrue);
      expect(dto.timezone, 'Africa/Algiers');
      expect(dto.toDomain().consentVersion, 'v2');
      expect(dto.toJson()['default_reminder'], 'one_day_before');
    });
  });

  group('TeamDto and TeamInviteDto', () {
    test(
      'handles unknown purpose/role, UTC conversion, and archived/deleted',
      () {
        final dto = TeamDto.fromJson(<String, dynamic>{
          'id': 't1',
          'name': '  Design Team  ',
          'purpose': 'rocket_science',
          'role': 'super_admin',
          'member_count': 4,
          'created_at': '2026-03-10T15:30:00+02:00',
          'archived_at': '2026-04-01T00:00:00Z',
        });

        expect(dto.name, 'Design Team');
        expect(dto.purpose, TeamPurpose.other);
        expect(dto.role, Role.member);
        expect(dto.isActive, isFalse);
        expect(dto.createdAt, DateTime.utc(2026, 3, 10, 13, 30));
        expect(dto.createdAt.isUtc, isTrue);

        final model = dto.toTeamWithRole();
        expect(model.team.name, 'Design Team');
        expect(model.role, Role.member);
        expect(model.memberCount, 4);
      },
    );

    test('TeamInviteDto reads code with invite_code fallback', () {
      final fromApi = TeamInviteDto.fromJson(<String, dynamic>{
        'team_id': 't1',
        'code': 'ABC234',
      });
      expect(fromApi.toDomain().code, 'ABC234');

      final fromNeon = TeamInviteDto.fromJson(<String, dynamic>{
        'id': 't1',
        'invite_code': 'XYZ789',
      });
      expect(fromNeon.toDomain().teamId, 't1');
      expect(fromNeon.toDomain().code, 'XYZ789');
    });
  });

  group('TeamMemberDto', () {
    test('falls back to member on unknown role and guards isLastAdmin', () {
      final dto = TeamMemberDto.fromJson(<String, dynamic>{
        'user_id': 'u1',
        'full_name': 'Karim',
        'role': 'owner',
        'joined_at': '2026-05-01T10:00:00+01:00',
        'is_last_admin': true,
      });

      expect(dto.role, Role.member);
      expect(dto.joinedAt.isUtc, isTrue);

      final domain = dto.toDomain(currentUserId: 'u1');
      expect(domain.isCurrentUser, isTrue);
      expect(domain.isLastAdmin, isFalse);
    });
  });

  group('TaskDto', () {
    test(
      'reads API keys first, falls back to Neon columns, maps null notes',
      () {
        final fromNeon = TaskDto.fromJson(<String, dynamic>{
          'id': 'task1',
          'team_id': 't1',
          'title': '  Write tests  ',
          'notes': null,
          'owner_id': 'u1',
          'created_by': 'u2',
          'status': 'unknown_status',
          'deadline': '2026-06-01T18:00:00+01:00',
          'reminder': 'unknown_reminder',
          'created_at': '2026-05-20T09:00:00Z',
          'completed_at': null,
        });

        expect(fromNeon.title, 'Write tests');
        expect(fromNeon.notes, '');
        expect(fromNeon.assigneeId, 'u1');
        expect(fromNeon.createdById, 'u2');
        expect(fromNeon.status, TaskStatus.todo);
        expect(fromNeon.reminderOffset, ReminderOffset.oneDayBefore);
        expect(fromNeon.deadline, DateTime.utc(2026, 6, 1, 17));
        expect(fromNeon.deadline.isUtc, isTrue);
        expect(fromNeon.version, 1);

        final view = fromNeon.toDomain(now: DateTime.utc(2026, 6, 2));
        expect(view.isOverdue, isTrue);
        expect(view.notes, '');
      },
    );

    test('prefers API keys over Neon fallback keys', () {
      final dto = TaskDto.fromJson(<String, dynamic>{
        'id': 'task2',
        'team_id': 't1',
        'title': 'Ship v1',
        'assignee_id': 'api_u',
        'owner_id': 'neon_u',
        'created_by_id': 'api_creator',
        'created_by': 'neon_creator',
        'reminder_offset': 'one_hour_before',
        'reminder': 'on_day',
        'status': 'in_progress',
        'deadline': '2026-06-10T12:00:00Z',
        'created_at': '2026-06-01T12:00:00Z',
      });

      expect(dto.assigneeId, 'api_u');
      expect(dto.createdById, 'api_creator');
      expect(dto.reminderOffset, ReminderOffset.oneHourBefore);
      expect(dto.status, TaskStatus.inProgress);
    });
  });

  group('TaskAssigneeDto', () {
    test('parses UTC completedAt and unknown status safely', () {
      final dto = TaskAssigneeDto.fromJson(<String, dynamic>{
        'task_id': 't1',
        'user_id': 'u1',
        'status': 'bogus',
        'completed_at': '2026-06-01T10:00:00+02:00',
      });
      expect(dto.status, TaskStatus.todo);
      expect(dto.completedAt, DateTime.utc(2026, 6, 1, 8));
      expect(dto.toJson()['status'], 'todo');
    });
  });

  group('NotificationDto', () {
    test('parses both API and Neon notification types and nullable fields', () {
      final fromNeon = NotificationDto.fromJson(<String, dynamic>{
        'id': 'n1',
        'type': 'due_soon',
        'created_at': '2026-06-01T08:00:00+01:00',
        'read_at': null,
        'team_id': null,
        'task_id': null,
        'actor_name': null,
      });

      expect(fromNeon.type, NotificationType.taskReminder);
      expect(fromNeon.createdAt.isUtc, isTrue);
      expect(fromNeon.toDomain().isRead, isFalse);

      final unknown = NotificationDto.fromJson(<String, dynamic>{
        'id': 'n2',
        'type': 'mystery_event',
        'created_at': '2026-06-01T08:00:00Z',
      });
      expect(unknown.type, NotificationType.taskAssigned);
    });
  });

  group('DeviceDto', () {
    test('reads token with push_token fallback and defensive platform', () {
      final dto = DeviceDto.fromJson(<String, dynamic>{
        'platform': 'windows',
        'push_token': 'fcm_tok_123',
      });
      expect(dto.platform, 'android');
      expect(dto.pushToken, 'fcm_tok_123');
      expect(dto.toJson()['token'], 'fcm_tok_123');
    });
  });
}

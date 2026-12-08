import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tandem/core/data/dto/user_dto.dart';
import 'package:tandem/core/database/local_database.dart';
import 'package:tandem/core/database/tables/notifications_local_table.dart';
import 'package:tandem/core/database/tables/profile_local_table.dart';
import 'package:tandem/core/database/tables/sync_meta_table.dart';
import 'package:tandem/core/database/tables/tasks_local_table.dart';
import 'package:tandem/core/database/tables/team_members_local_table.dart';
import 'package:tandem/core/database/tables/teams_local_table.dart';
import 'package:tandem/core/domain/enums/notification_type.dart';
import 'package:tandem/core/domain/enums/reminder_offset.dart';
import 'package:tandem/core/domain/enums/task_status.dart';
import 'package:tandem/core/domain/enums/team_purpose.dart';
import 'package:tandem/core/domain/models/alert_view_model.dart';
import 'package:tandem/core/domain/models/task_view_model.dart';
import 'package:tandem/core/domain/models/team_member_view_model.dart';
import 'package:tandem/core/domain/models/team_model.dart';
import 'package:tandem/core/domain/models/team_with_role_model.dart';
import 'package:tandem/core/permissions/role.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  group('LocalDatabase & tables', () {
    test(
      'creates all tables with foreign keys ON and preserves data on upgrade',
      () async {
        final tempDir = await Directory.systemTemp.createTemp(
          'tandem_db_test_',
        );
        addTearDown(() => tempDir.delete(recursive: true));
        final dbPath = p.join(tempDir.path, 'test.db');

        final dbV1 = LocalDatabase(
          databaseFactoryOverride: databaseFactoryFfi,
          databasePath: dbPath,
          version: 1,
        );
        final rawV1 = await dbV1.database;
        final fkResult = await rawV1.rawQuery('PRAGMA foreign_keys');
        expect(fkResult.single.values.single, 1);

        final teamsTable = TeamsLocalTable(dbV1);
        await teamsTable.insert(
          TeamLocalRecord(
            accountId: 'u1',
            id: 't1',
            name: 'Alpha',
            purpose: TeamPurpose.other,
            myRole: Role.admin,
            memberCount: 1,
            createdAt: DateTime.utc(2026),
          ),
        );
        await dbV1.close();

        // Reopen at version 2: onUpgrade must NOT drop user data.
        final dbV2 = LocalDatabase(
          databaseFactoryOverride: databaseFactoryFfi,
          databasePath: dbPath,
          version: 2,
        );
        final teamsTableV2 = TeamsLocalTable(dbV2);
        final list = await teamsTableV2.listForAccount('u1');
        expect(list, hasLength(1));
        expect(list.single.name, 'Alpha');
        await dbV2.close();
      },
    );

    test('replaceAll, per-account isolation, and clearAccountData', () async {
      final localDb = LocalDatabase(
        databaseFactoryOverride: databaseFactoryFfi,
        databasePath: inMemoryDatabasePath,
      );
      addTearDown(localDb.close);

      final teamsTable = TeamsLocalTable(localDb);
      final membersTable = TeamMembersLocalTable(localDb);
      final tasksTable = TasksLocalTable(localDb);
      final alertsTable = NotificationsLocalTable(localDb);
      final profileTable = ProfileLocalTable(localDb);
      final syncMetaTable = SyncMetaTable(localDb);

      final t1 = TeamWithRole(
        team: Team(
          id: 't1',
          name: 'Team 1',
          purpose: TeamPurpose.studentProject,
          createdAt: DateTime.utc(2026),
        ),
        role: Role.admin,
        memberCount: 2,
      );
      final t2 = TeamWithRole(
        team: Team(
          id: 't2',
          name: 'Team 2',
          purpose: TeamPurpose.other,
          createdAt: DateTime.utc(2026, 2),
        ),
        role: Role.member,
        memberCount: 3,
      );

      // Seed account A and account B.
      await teamsTable.replaceAll(
        accountId: 'acc_a',
        items: <TeamLocalRecord>[
          TeamLocalRecord.fromDomain('acc_a', t1),
          TeamLocalRecord.fromDomain('acc_a', t2),
        ],
      );
      await teamsTable.replaceAll(
        accountId: 'acc_b',
        items: <TeamLocalRecord>[TeamLocalRecord.fromDomain('acc_b', t1)],
      );
      expect(await teamsTable.listForAccount('acc_a'), hasLength(2));
      expect(await teamsTable.listForAccount('acc_b'), hasLength(1));
      expect(
        await syncMetaTable.lastSyncedAt(
          accountId: 'acc_a',
          syncKey: 'teams_local',
        ),
        isNotNull,
      );

      // replaceAll removes t2 for acc_a without touching acc_b.
      await teamsTable.replaceAll(
        accountId: 'acc_a',
        items: <TeamLocalRecord>[TeamLocalRecord.fromDomain('acc_a', t1)],
      );
      expect(await teamsTable.listForAccount('acc_a'), hasLength(1));
      expect(await teamsTable.listForAccount('acc_b'), hasLength(1));

      await membersTable.insert(
        TeamMemberLocalRecord.fromDomain(
          accountId: 'acc_a',
          teamId: 't1',
          model: TeamMemberView(
            userId: 'acc_a',
            fullName: 'Amina',
            role: Role.admin,
            joinedAt: DateTime.utc(2026),
            isCurrentUser: true,
            isLastAdmin: true,
          ),
        ),
      );
      await tasksTable.insert(
        TaskLocalRecord.fromDomain(
          'acc_a',
          TaskView(
            id: 'task1',
            teamId: 't1',
            title: 'Task 1',
            notes: '',
            assigneeId: 'acc_a',
            assigneeName: 'Amina',
            createdById: 'acc_a',
            createdByName: 'Amina',
            deadline: DateTime.utc(2026, 6),
            reminderOffset: ReminderOffset.oneDayBefore,
            status: TaskStatus.todo,
            createdAt: DateTime.utc(2026),
            isOverdue: false,
            dueTomorrow: false,
            version: 1,
          ),
        ),
      );
      await alertsTable.insert(
        NotificationLocalRecord.fromDomain(
          'acc_a',
          AlertView(
            id: 'n1',
            type: NotificationType.taskAssigned,
            createdAt: DateTime.utc(2026),
          ),
        ),
      );
      await profileTable.insert(
        const ProfileLocalRecord(
          accountId: 'acc_a',
          user: UserDto(
            id: 'acc_a',
            fullName: 'Amina',
            email: 'amina@tandem.example',
          ),
        ),
      );

      // Clear account A -> all A rows gone, B untouched.
      await localDb.clearAccountData('acc_a');
      expect(await teamsTable.listForAccount('acc_a'), isEmpty);
      expect(
        await membersTable.listForTeam(accountId: 'acc_a', teamId: 't1'),
        isEmpty,
      );
      expect(
        await tasksTable.listForTeam(accountId: 'acc_a', teamId: 't1'),
        isEmpty,
      );
      expect(await alertsTable.listForAccount('acc_a'), isEmpty);
      expect(await profileTable.getById('acc_a'), isNull);
      expect(
        await syncMetaTable.lastSyncedAt(
          accountId: 'acc_a',
          syncKey: 'teams_local',
        ),
        isNull,
      );

      expect(await teamsTable.listForAccount('acc_b'), hasLength(1));
    });
  });
}

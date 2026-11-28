import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/permissions/permission.dart';
import 'package:tandem/core/permissions/role.dart';
import 'package:tandem/core/permissions/role_permissions.dart';

typedef _Row = ({bool member, bool manager, bool admin});

/// Copied from `backend/app/core/permissions.py` (pinned there by
/// `tests/test_permissions.py`). Change both tests together.
const Map<Permission, _Row> _expected = <Permission, _Row>{
  Permission.viewTeam: (member: true, manager: true, admin: true),
  Permission.changeOwnTaskStatus: (member: true, manager: true, admin: true),
  Permission.createTask: (member: false, manager: true, admin: true),
  Permission.assignTask: (member: false, manager: true, admin: true),
  Permission.editTask: (member: false, manager: true, admin: true),
  Permission.deleteTask: (member: false, manager: true, admin: true),
  Permission.manageMembers: (member: false, manager: false, admin: true),
  Permission.manageRoles: (member: false, manager: false, admin: true),
  Permission.manageTeam: (member: false, manager: false, admin: true),
};

void main() {
  group('permission matrix', () {
    test('the expected table covers every permission exactly once', () {
      expect(_expected.keys.toSet(), Permission.values.toSet());
      expect(Permission.values, hasLength(9));
    });

    for (final entry in _expected.entries) {
      final permission = entry.key;
      final row = entry.value;
      test('${permission.apiValue}: member/manager/admin', () {
        expect(can(Role.member, permission), row.member);
        expect(can(Role.manager, permission), row.manager);
        expect(can(Role.admin, permission), row.admin);
      });
    }

    test('each role holds exactly the permissions of the table', () {
      for (final role in Role.values) {
        final expected = <Permission>{
          for (final e in _expected.entries)
            if (switch (role) {
              Role.member => e.value.member,
              Role.manager => e.value.manager,
              Role.admin => e.value.admin,
            })
              e.key,
        };
        expect(permissionsFor(role), expected, reason: role.apiValue);
      }
    });

    test('roles are nested: member < manager < admin', () {
      expect(
        permissionsFor(Role.manager).containsAll(permissionsFor(Role.member)),
        isTrue,
      );
      expect(
        permissionsFor(Role.admin).containsAll(permissionsFor(Role.manager)),
        isTrue,
      );
    });

    test('only an admin manages members, roles and the team', () {
      for (final permission in <Permission>[
        Permission.manageMembers,
        Permission.manageRoles,
        Permission.manageTeam,
      ]) {
        expect(can(Role.member, permission), isFalse);
        expect(can(Role.manager, permission), isFalse);
        expect(can(Role.admin, permission), isTrue);
      }
    });
  });

  group('null and unknown roles', () {
    test('a null role grants nothing', () {
      for (final permission in Permission.values) {
        expect(can(null, permission), isFalse, reason: permission.apiValue);
      }
      expect(permissionsFor(null), isEmpty);
    });

    test('an unknown or null role name grants nothing', () {
      for (final name in <String?>[
        null,
        '',
        'owner',
        'ADMIN',
        ' admin',
        'superuser',
      ]) {
        for (final permission in Permission.values) {
          expect(canByRoleName(name, permission), isFalse, reason: '$name');
        }
      }
    });

    test('a known role name behaves like the enum', () {
      expect(canByRoleName('admin', Permission.manageRoles), isTrue);
      expect(canByRoleName('manager', Permission.manageRoles), isFalse);
      expect(canByRoleName('member', Permission.viewTeam), isTrue);
    });

    test('the returned sets cannot be modified', () {
      expect(
        () => permissionsFor(Role.admin).add(Permission.viewTeam),
        throwsUnsupportedError,
      );
      expect(
        () => permissionsFor(null).add(Permission.viewTeam),
        throwsUnsupportedError,
      );
    });
  });

  group('enums', () {
    test('Role values are the Neon team_role values', () {
      expect(Role.values.map((r) => r.apiValue).toList(), <String>[
        'admin',
        'manager',
        'member',
      ]);
    });

    test('Role round-trips and rejects unknown values', () {
      for (final role in Role.values) {
        expect(Role.fromApi(role.apiValue), role);
        expect(Role.tryFromApi(role.apiValue), role);
      }
      expect(() => Role.fromApi('owner'), throwsFormatException);
      expect(Role.tryFromApi('owner'), isNull);
      expect(Role.tryFromApi(null), isNull);
    });

    test('Permission values are the backend strings', () {
      expect(Permission.values.map((p) => p.apiValue).toList(), <String>[
        'view_team',
        'change_own_task_status',
        'create_task',
        'assign_task',
        'edit_task',
        'delete_task',
        'manage_members',
        'manage_roles',
        'manage_team',
      ]);
    });

    test('Permission round-trips and rejects unknown values', () {
      for (final permission in Permission.values) {
        expect(Permission.fromApi(permission.apiValue), permission);
      }
      expect(() => Permission.fromApi('invite'), throwsFormatException);
    });
  });
}

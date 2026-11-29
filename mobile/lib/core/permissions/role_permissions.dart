import 'package:tandem/core/permissions/permission.dart';
import 'package:tandem/core/permissions/role.dart';

/// Must stay identical to `ROLE_PERMISSIONS` in
/// `backend/app/core/permissions.py` (pinned by `tests/test_permissions.py`).
/// If one side changes, change the other and both tests together.
///
/// Admin manages members and roles and can do everything a Manager can.
const Set<Permission> _memberPermissions = <Permission>{
  Permission.viewTeam,
  Permission.changeOwnTaskStatus,
};

const Set<Permission> _managerPermissions = <Permission>{
  ..._memberPermissions,
  Permission.createTask,
  Permission.assignTask,
  Permission.editTask,
  Permission.deleteTask,
};

const Set<Permission> _adminPermissions = <Permission>{
  ..._managerPermissions,
  Permission.manageMembers,
  Permission.manageRoles,
  Permission.manageTeam,
};

/// The matrix. Every [Role] has an entry.
const Map<Role, Set<Permission>> rolePermissions = <Role, Set<Permission>>{
  Role.member: _memberPermissions,
  Role.manager: _managerPermissions,
  Role.admin: _adminPermissions,
};

/// What [role] may do. A null role (no membership) may do nothing.
/// The returned set is constant and cannot be modified.
Set<Permission> permissionsFor(Role? role) {
  if (role == null) return const <Permission>{};
  return rolePermissions[role] ?? const <Permission>{};
}

/// Whether [role] holds [permission]. False for a null role.
///
/// `changeOwnTaskStatus` is about the person's own tasks: holding it does not
/// prove ownership, so task screens must still check the assignee.
bool can(Role? role, Permission permission) =>
    permissionsFor(role).contains(permission);

/// Same as [can], for a role that arrives as a string. An unknown or null
/// role grants nothing, like the backend.
bool canByRoleName(String? roleName, Permission permission) =>
    can(Role.tryFromApi(roleName), permission);

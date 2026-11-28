/// What a role may do. Exactly the nine values of the backend
/// `Permission` enum in `backend/app/core/permissions.py`.
///
/// Checks in the app are UX only. The backend decides for real.
enum Permission {
  viewTeam('view_team'),
  changeOwnTaskStatus('change_own_task_status'),
  createTask('create_task'),
  assignTask('assign_task'),
  editTask('edit_task'),
  deleteTask('delete_task'),
  manageMembers('manage_members'),
  manageRoles('manage_roles'),
  manageTeam('manage_team');

  const Permission(this.apiValue);

  /// The string the backend uses.
  final String apiValue;

  /// Throws [FormatException] for an unknown value.
  static Permission fromApi(String value) {
    for (final permission in values) {
      if (permission.apiValue == value) return permission;
    }
    throw FormatException('Unknown permission: $value');
  }
}

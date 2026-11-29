/// How a sheet on the members screen ended. The screen decides what to show
/// next from this, so a sheet never has to know about the screen.
enum MemberActionOutcome {
  /// The role was changed.
  roleChanged,

  /// The member was removed.
  removed,

  /// The person asked to remove the member instead of changing the role.
  removeRequested,

  /// The repository refused: it would leave the team without an Admin.
  lastAdmin,

  /// The member is no longer in the team (someone else removed them).
  stale,

  /// The person may no longer do this (their own role changed meanwhile).
  forbidden,
}

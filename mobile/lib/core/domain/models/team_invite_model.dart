/// The invite code of one team. Only returned to people who hold
/// `manage_members`.
class TeamInvite {
  const TeamInvite({required this.teamId, required this.code});

  final String teamId;

  /// Six characters of `ABCDEFGHJKLMNPQRSTUVWXYZ23456789` (Neon
  /// `teams_invite_code_format`).
  final String code;

  @override
  bool operator ==(Object other) =>
      other is TeamInvite && other.teamId == teamId && other.code == code;

  @override
  int get hashCode => Object.hash(teamId, code);
}

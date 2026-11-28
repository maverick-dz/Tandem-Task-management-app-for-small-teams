import 'package:tandem/core/permissions/role.dart';

/// One member of a team, as the member list shows them.
///
/// There is no email: no design shows one yet. [isLastAdmin] is computed by the
/// repository, so screens never have to count Admins themselves.
class TeamMemberView {
  const TeamMemberView({
    required this.userId,
    required this.fullName,
    required this.role,
    required this.joinedAt,
    required this.isCurrentUser,
    required this.isLastAdmin,
  }) : assert(
         !isLastAdmin || role == Role.admin,
         'only an Admin can be the last Admin',
       );

  final String userId;
  final String fullName;
  final Role role;
  final DateTime joinedAt;

  /// True for the signed-in person (the "You" badge).
  final bool isCurrentUser;

  /// True when this person is the only Admin of the team. Their role cannot
  /// be changed and they cannot be removed.
  final bool isLastAdmin;

  /// First letter of the name, for the avatar. `?` for a blank name.
  String get initial {
    final trimmed = fullName.trim();
    return trimmed.isEmpty ? '?' : String.fromCharCode(trimmed.runes.first);
  }

  @override
  bool operator ==(Object other) =>
      other is TeamMemberView &&
      other.userId == userId &&
      other.fullName == fullName &&
      other.role == role &&
      other.joinedAt == joinedAt &&
      other.isCurrentUser == isCurrentUser &&
      other.isLastAdmin == isLastAdmin;

  @override
  int get hashCode =>
      Object.hash(userId, fullName, role, joinedAt, isCurrentUser, isLastAdmin);
}

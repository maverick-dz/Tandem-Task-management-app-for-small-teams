import 'package:tandem/core/permissions/role.dart';

/// A row of the Neon `team_members` table. The key is (teamId, userId).
class MembershipRecord {
  MembershipRecord({
    required this.teamId,
    required this.userId,
    required this.role,
    required this.joinedAt,
  });

  final String teamId;
  final String userId;
  Role role;
  final DateTime joinedAt;
}

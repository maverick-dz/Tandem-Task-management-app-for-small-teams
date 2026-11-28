import 'package:tandem/core/domain/models/team_model.dart';
import 'package:tandem/core/permissions/role.dart';

/// A team and the signed-in person's role in it, with the number of members.
///
/// A view model of the app, not a database row.
class TeamWithRole {
  const TeamWithRole({
    required this.team,
    required this.role,
    required this.memberCount,
  }) : assert(memberCount >= 0, 'memberCount cannot be negative');

  final Team team;
  final Role role;
  final int memberCount;

  String get id => team.id;
  String get name => team.name;

  TeamWithRole copyWith({Team? team, Role? role, int? memberCount}) =>
      TeamWithRole(
        team: team ?? this.team,
        role: role ?? this.role,
        memberCount: memberCount ?? this.memberCount,
      );

  @override
  bool operator ==(Object other) =>
      other is TeamWithRole &&
      other.team == team &&
      other.role == role &&
      other.memberCount == memberCount;

  @override
  int get hashCode => Object.hash(team, role, memberCount);
}

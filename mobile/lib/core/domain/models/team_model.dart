import 'package:tandem/core/domain/enums/team_purpose.dart';

/// A team. Mirrors the public part of the Neon `teams` row.
///
/// There is no invite code here on purpose: it is only handed out through
/// `TeamInvite`, to people who may manage members.
class Team {
  const Team({
    required this.id,
    required this.name,
    required this.purpose,
    required this.createdAt,
  });

  final String id;
  final String name;
  final TeamPurpose purpose;
  final DateTime createdAt;

  Team copyWith({String? name, TeamPurpose? purpose}) => Team(
    id: id,
    name: name ?? this.name,
    purpose: purpose ?? this.purpose,
    createdAt: createdAt,
  );

  @override
  bool operator ==(Object other) =>
      other is Team &&
      other.id == id &&
      other.name == name &&
      other.purpose == purpose &&
      other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(id, name, purpose, createdAt);
}

import 'package:tandem/core/data/dto/dto_parsers.dart';
import 'package:tandem/core/domain/enums/team_purpose.dart';
import 'package:tandem/core/domain/models/team_invite_model.dart';
import 'package:tandem/core/domain/models/team_model.dart';
import 'package:tandem/core/domain/models/team_with_role_model.dart';
import 'package:tandem/core/permissions/role.dart';

/// DTO mirroring the Neon `teams` row and the API `TeamOut` /
/// `TeamWithRoleOut` payloads.
class TeamDto {
  const TeamDto({
    required this.id,
    required this.name,
    required this.purpose,
    required this.createdAt,
    this.createdBy,
    this.updatedAt,
    this.archivedAt,
    this.deletedAt,
    this.organisationId,
    this.role,
    this.memberCount,
  });

  factory TeamDto.fromJson(Map<String, dynamic> json) => TeamDto(
    id: (json['id'] as String?) ?? '',
    name: (json['name'] as String?)?.trim() ?? '',
    purpose: parseTeamPurpose(json['purpose']),
    createdAt: parseUtcDateTime(json['created_at']),
    createdBy: json['created_by'] as String?,
    updatedAt: tryParseUtcDateTime(json['updated_at']),
    archivedAt: tryParseUtcDateTime(json['archived_at']),
    deletedAt: tryParseUtcDateTime(json['deleted_at']),
    organisationId: json['organisation_id'] as String?,
    role: json['role'] != null ? parseRole(json['role']) : null,
    memberCount: (json['member_count'] as num?)?.toInt(),
  );

  final String id;
  final String name;
  final TeamPurpose purpose;
  final DateTime createdAt;
  final String? createdBy;
  final DateTime? updatedAt;
  final DateTime? archivedAt;
  final DateTime? deletedAt;
  final String? organisationId;
  final Role? role;
  final int? memberCount;

  /// Archived or deleted teams never appear in lists.
  bool get isActive => archivedAt == null && deletedAt == null;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'name': name,
    'purpose': purpose.apiValue,
    'created_at': toUtcIso8601(createdAt),
    if (createdBy != null) 'created_by': createdBy,
    if (updatedAt != null) 'updated_at': toUtcIso8601(updatedAt!),
    if (archivedAt != null) 'archived_at': toUtcIso8601(archivedAt!),
    if (deletedAt != null) 'deleted_at': toUtcIso8601(deletedAt!),
    if (organisationId != null) 'organisation_id': organisationId,
    if (role != null) 'role': role!.apiValue,
    if (memberCount != null) 'member_count': memberCount,
  };

  Team toTeam() =>
      Team(id: id, name: name, purpose: purpose, createdAt: createdAt);

  TeamWithRole toTeamWithRole() {
    final count = memberCount ?? 0;
    return TeamWithRole(
      team: toTeam(),
      role: role ?? Role.member,
      memberCount: count < 0 ? 0 : count,
    );
  }
}

/// DTO for `GET /teams/{id}/invite`.
///
/// Reads API `code` first, falling back to Neon `invite_code`.
class TeamInviteDto {
  const TeamInviteDto({required this.teamId, required this.code});

  factory TeamInviteDto.fromJson(Map<String, dynamic> json) => TeamInviteDto(
    teamId: readString(json, 'team_id', 'id') ?? '',
    code: readString(json, 'code', 'invite_code') ?? '',
  );

  final String teamId;
  final String code;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'team_id': teamId,
    'code': code,
  };

  TeamInvite toDomain() => TeamInvite(teamId: teamId, code: code);
}

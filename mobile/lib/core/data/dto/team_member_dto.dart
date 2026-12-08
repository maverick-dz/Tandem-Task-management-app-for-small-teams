import 'package:tandem/core/data/dto/dto_parsers.dart';
import 'package:tandem/core/domain/models/team_member_view_model.dart';
import 'package:tandem/core/permissions/role.dart';

/// DTO mirroring the Neon `team_members` row and the API `MemberOut` payload.
class TeamMemberDto {
  const TeamMemberDto({
    required this.userId,
    required this.fullName,
    required this.role,
    required this.joinedAt,
    this.teamId,
    this.isCurrentUser,
    this.isLastAdmin,
  });

  factory TeamMemberDto.fromJson(Map<String, dynamic> json) => TeamMemberDto(
    teamId: json['team_id'] as String?,
    userId: (json['user_id'] as String?) ?? '',
    fullName: (json['full_name'] as String?)?.trim() ?? '',
    role: parseRole(json['role']),
    joinedAt: parseUtcDateTime(json['joined_at']),
    isCurrentUser: json['is_current_user'] as bool?,
    isLastAdmin: json['is_last_admin'] as bool?,
  );

  final String? teamId;
  final String userId;
  final String fullName;
  final Role role;
  final DateTime joinedAt;
  final bool? isCurrentUser;
  final bool? isLastAdmin;

  Map<String, dynamic> toJson() => <String, dynamic>{
    if (teamId != null) 'team_id': teamId,
    'user_id': userId,
    'full_name': fullName,
    'role': role.apiValue,
    'joined_at': toUtcIso8601(joinedAt),
    if (isCurrentUser != null) 'is_current_user': isCurrentUser,
    if (isLastAdmin != null) 'is_last_admin': isLastAdmin,
  };

  TeamMemberView toDomain({String? currentUserId, bool? isLastAdminOverride}) {
    final me =
        isCurrentUser ?? (currentUserId != null && userId == currentUserId);
    final rawLastAdmin = isLastAdminOverride ?? isLastAdmin ?? false;
    return TeamMemberView(
      userId: userId,
      fullName: fullName,
      role: role,
      joinedAt: joinedAt,
      isCurrentUser: me,
      isLastAdmin: role == Role.admin && rawLastAdmin,
    );
  }
}

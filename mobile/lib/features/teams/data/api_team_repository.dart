import 'package:dio/dio.dart';
import 'package:tandem/core/data/dto/team_dto.dart';
import 'package:tandem/core/data/dto/team_member_dto.dart';
import 'package:tandem/core/domain/enums/team_purpose.dart';
import 'package:tandem/core/domain/models/team_invite_model.dart';
import 'package:tandem/core/domain/models/team_member_view_model.dart';
import 'package:tandem/core/domain/models/team_model.dart';
import 'package:tandem/core/domain/models/team_with_role_model.dart';
import 'package:tandem/core/network/api_client.dart';
import 'package:tandem/core/permissions/role.dart';
import 'package:tandem/features/teams/data/team_repository.dart';

/// Remote-only [TeamRepository] backed by the FastAPI backend via [Dio].
class TeamApiRepo implements TeamRepository {
  TeamApiRepo({Dio? dio}) : _dio = dio ?? ApiClient.getInstance().dio;

  final Dio _dio;

  @override
  Future<List<TeamWithRole>> listMyTeams({required String userId}) async {
    final response = await guardApi(
      () => _dio.get<List<dynamic>>('/teams'),
    );
    final list = response.data ?? const <dynamic>[];
    final teams = <TeamWithRole>[];
    for (final item in list) {
      if (item is Map<String, dynamic>) {
        final dto = TeamDto.fromJson(item);
        if (dto.isActive) teams.add(dto.toTeamWithRole());
      }
    }
    return teams;
  }

  @override
  Future<TeamWithRole> getTeam({
    required String userId,
    required String teamId,
  }) async {
    final response = await guardApi(
      () => _dio.get<Map<String, dynamic>>('/teams/$teamId'),
    );
    return TeamDto.fromJson(response.data!).toTeamWithRole();
  }

  @override
  Future<Team> createTeam({
    required String userId,
    required String name,
    required TeamPurpose purpose,
  }) async {
    final response = await guardApi(
      () => _dio.post<Map<String, dynamic>>(
        '/teams',
        data: <String, dynamic>{
          'name': name.trim(),
          'purpose': purpose.apiValue,
        },
      ),
    );
    return TeamDto.fromJson(response.data!).toTeam();
  }

  @override
  Future<TeamWithRole> joinTeam({
    required String userId,
    required String inviteCode,
  }) async {
    final response = await guardApi(
      () => _dio.post<Map<String, dynamic>>(
        '/teams/join',
        data: <String, dynamic>{'invite_code': inviteCode},
      ),
    );
    return TeamDto.fromJson(response.data!).toTeamWithRole();
  }

  @override
  Future<List<TeamMemberView>> listMembers({
    required String userId,
    required String teamId,
  }) async {
    final response = await guardApi(
      () => _dio.get<List<dynamic>>('/teams/$teamId/members'),
    );
    final list = response.data ?? const <dynamic>[];
    return <TeamMemberView>[
      for (final item in list)
        if (item is Map<String, dynamic>)
          TeamMemberDto.fromJson(item).toDomain(currentUserId: userId),
    ];
  }

  @override
  Future<TeamMemberView> changeRole({
    required String userId,
    required String teamId,
    required String memberId,
    required Role role,
  }) async {
    final response = await guardApi(
      () => _dio.patch<Map<String, dynamic>>(
        '/teams/$teamId/members/$memberId/role',
        data: <String, dynamic>{'role': role.apiValue},
      ),
    );
    return TeamMemberDto.fromJson(
      response.data!,
    ).toDomain(currentUserId: userId);
  }

  @override
  Future<void> removeMember({
    required String userId,
    required String teamId,
    required String memberId,
  }) => guardApi(
    () => _dio.delete<void>('/teams/$teamId/members/$memberId'),
  );

  @override
  Future<TeamInvite> getInvite({
    required String userId,
    required String teamId,
  }) async {
    final response = await guardApi(
      () => _dio.get<Map<String, dynamic>>('/teams/$teamId/invite'),
    );
    return TeamInviteDto.fromJson(response.data!).toDomain();
  }

  @override
  Future<Team> updateTeam({
    required String userId,
    required String teamId,
    required String name,
    required TeamPurpose purpose,
  }) async {
    final response = await guardApi(
      () => _dio.patch<Map<String, dynamic>>(
        '/teams/$teamId',
        data: <String, dynamic>{
          'name': name.trim(),
          'purpose': purpose.apiValue,
        },
      ),
    );
    return TeamDto.fromJson(response.data!).toTeam();
  }
}

import 'package:tandem/core/config/app_config.dart';
import 'package:tandem/core/domain/enums/team_purpose.dart';
import 'package:tandem/core/domain/models/team_invite_model.dart';
import 'package:tandem/core/domain/models/team_member_view_model.dart';
import 'package:tandem/core/domain/models/team_model.dart';
import 'package:tandem/core/domain/models/team_with_role_model.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/core/permissions/role.dart';
import 'package:tandem/features/teams/data/cached_team_repository.dart';
import 'package:tandem/features/teams/data/mock_team_repository.dart';

/// Everything the team screens need. Every failure is an `ApiError`.
abstract interface class TeamRepository {
  static TeamRepository? _instance;

  /// Returns the singleton [TeamRepository] based on [AppConfig.useMockTeams].
  static TeamRepository getInstance() => _instance ??= AppConfig.useMockTeams
      ? MockTeamRepository(
          store: MockStore.shared(),
          controls: MockControls.fromEnvironment(),
        )
      : TeamCachedRepo();

  /// Replaces the singleton for tests.
  static void setInstance(TeamRepository instance) {
    _instance = instance;
  }

  /// The teams [userId] belongs to, oldest membership first. Teams that are
  /// deleted or archived are left out.
  Future<List<TeamWithRole>> listMyTeams({required String userId});

  /// One team with the role of [userId]. Throws `notFound` when [userId] is not
  /// a member, so the existence of the team is not revealed.
  Future<TeamWithRole> getTeam({
    required String userId,
    required String teamId,
  });

  /// Creates a team and makes [userId] its Admin. Throws `validation` for a name
  /// that is empty or longer than 80 characters.
  Future<Team> createTeam({
    required String userId,
    required String name,
    required TeamPurpose purpose,
  });

  /// Joins the team with [inviteCode] (spaces, hyphens and letter case are
  /// ignored) as a Member, and tells the team's Admins.
  ///
  /// Throws `INVALID_INVITE_CODE` for a badly formed code and for an unknown
  /// one alike, and `ALREADY_MEMBER` when [userId] is already in the team.
  Future<TeamWithRole> joinTeam({
    required String userId,
    required String inviteCode,
  });

  /// The members of a team: Admins first, then Managers, then Members, each
  /// group by name.
  Future<List<TeamMemberView>> listMembers({
    required String userId,
    required String teamId,
  });

  /// Gives [memberId] the role [role]. Needs `manage_roles`. The same role is a
  /// no-op. Throws `LAST_ADMIN` when it would leave the team without an Admin.
  Future<TeamMemberView> changeRole({
    required String userId,
    required String teamId,
    required String memberId,
    required Role role,
  });

  /// Removes [memberId] from the team. Needs `manage_members`. Only the
  /// membership goes: tasks and alerts are untouched. Nobody can remove
  /// themselves.
  Future<void> removeMember({
    required String userId,
    required String teamId,
    required String memberId,
  });

  /// The invite code of a team. Needs `manage_members`.
  Future<TeamInvite> getInvite({
    required String userId,
    required String teamId,
  });

  /// Renames a team or changes its purpose. Needs `manage_team`.
  Future<Team> updateTeam({
    required String userId,
    required String teamId,
    required String name,
    required TeamPurpose purpose,
  });
}

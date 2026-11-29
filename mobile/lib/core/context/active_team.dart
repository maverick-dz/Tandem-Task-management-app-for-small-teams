import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/models/team_with_role_model.dart';
import 'package:tandem/core/permissions/role.dart';

enum ActiveTeamStatus {
  /// Teams have not been loaded yet for this account.
  unresolved,

  /// Loaded, and the person is in no team.
  none,

  /// A team is active.
  selected,
}

/// Which team the person is looking at, and their role in it.
class ActiveTeamState {
  const ActiveTeamState.unresolved()
    : status = ActiveTeamStatus.unresolved,
      teamId = null,
      role = null,
      teamName = null;

  const ActiveTeamState.none()
    : status = ActiveTeamStatus.none,
      teamId = null,
      role = null,
      teamName = null;

  const ActiveTeamState.selected({
    required String this.teamId,
    required Role this.role,
    required String this.teamName,
  }) : status = ActiveTeamStatus.selected;

  final ActiveTeamStatus status;
  final String? teamId;
  final Role? role;
  final String? teamName;

  bool get isSelected => status == ActiveTeamStatus.selected;

  @override
  bool operator ==(Object other) =>
      other is ActiveTeamState &&
      other.status == status &&
      other.teamId == teamId &&
      other.role == role &&
      other.teamName == teamName;

  @override
  int get hashCode => Object.hash(status, teamId, role, teamName);
}

/// Written by the teams feature only. Held in memory: a restart forgets the
/// choice.
///
/// It starts again from `unresolved` whenever the signed-in account changes
/// (including signing out), so one account never sees another's team.
class ActiveTeamNotifier extends Notifier<ActiveTeamState> {
  String? _preferredTeamId;

  @override
  ActiveTeamState build() {
    ref.watch(authStateProvider.select((s) => s.user?.id));
    _preferredTeamId = null;
    return const ActiveTeamState.unresolved();
  }

  /// Applies a fresh list of the person's teams, oldest membership first.
  ///
  /// Keeps the team already chosen if it is still in the list, else falls back
  /// to the earliest-joined team, else to "no team". Also refreshes the role
  /// and name, so call it again whenever the person's own role may have
  /// changed.
  void resolve(List<TeamWithRole> teams) {
    if (teams.isEmpty) {
      _preferredTeamId = null;
      state = const ActiveTeamState.none();
      return;
    }
    final chosen = teams.firstWhere(
      (t) => t.id == _preferredTeamId,
      orElse: () => teams.first,
    );
    _apply(chosen);
  }

  /// An explicit choice: the switcher, or a team just created or joined.
  void select(TeamWithRole team) => _apply(team);

  void _apply(TeamWithRole team) {
    _preferredTeamId = team.id;
    state = ActiveTeamState.selected(
      teamId: team.id,
      role: team.role,
      teamName: team.name,
    );
  }
}

final activeTeamProvider =
    NotifierProvider<ActiveTeamNotifier, ActiveTeamState>(
      ActiveTeamNotifier.new,
    );

/// The active team's id, or null.
final activeTeamIdProvider = Provider<String?>(
  (ref) => ref.watch(activeTeamProvider.select((s) => s.teamId)),
);

/// The person's role in the active team, or null.
final activeRoleProvider = Provider<Role?>(
  (ref) => ref.watch(activeTeamProvider.select((s) => s.role)),
);

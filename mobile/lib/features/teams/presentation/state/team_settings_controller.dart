import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/enums/team_purpose.dart';
import 'package:tandem/core/domain/models/team_model.dart';
import 'package:tandem/core/domain/validation/field_validators.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/features/teams/data/team_repository.dart';
import 'package:tandem/features/teams/presentation/state/my_teams_controller.dart';

/// What the team settings screen shows (screen 046).
class TeamSettingsState {
  const TeamSettingsState({
    this.submitting = false,
    this.error,
    this.nameIssue,
  });

  final bool submitting;

  /// A failure that is not about the name: shown in a banner.
  final ApiError? error;
  final FieldIssue? nameIssue;
}

/// Saves the name of one team. The purpose is not on the design, so it is sent
/// back unchanged.
///
/// After a save it loads the teams again, so the active team's name (and the
/// switcher) show the new name. A failed reload must not look like a failed
/// save, so it is ignored.
class TeamSettingsController extends Notifier<TeamSettingsState> {
  TeamSettingsController(this.teamId);

  final String teamId;
  int _epoch = 0;

  @override
  TeamSettingsState build() {
    // A different account starts from a clean form.
    ref.watch(signedInUserProvider.select((u) => u?.id));
    _epoch++;
    return const TeamSettingsState();
  }

  bool _stale(int epoch, String userId) =>
      !ref.mounted ||
      epoch != _epoch ||
      ref.read(signedInUserProvider)?.id != userId;

  /// Called when the person edits the name.
  void clearMessages() {
    if (state.error == null && state.nameIssue == null) return;
    state = TeamSettingsState(submitting: state.submitting);
  }

  /// Returns the saved team, or null when nothing was saved (invalid name,
  /// already saving, failure, or a stale answer). Failures are in
  /// [TeamSettingsState.error].
  Future<Team?> save({
    required String name,
    required TeamPurpose purpose,
  }) async {
    if (state.submitting) return null;
    final issue = validateTeamName(name);
    if (issue != null) {
      state = TeamSettingsState(nameIssue: issue);
      return null;
    }
    final user = ref.read(signedInUserProvider);
    if (user == null) return null;

    final epoch = _epoch;
    state = const TeamSettingsState(submitting: true);
    try {
      final team = await ref
          .read(teamRepositoryProvider)
          .updateTeam(
            userId: user.id,
            teamId: teamId,
            name: name.trim(),
            purpose: purpose,
          );
      if (_stale(epoch, user.id)) return null;
      state = const TeamSettingsState();
      try {
        await ref.read(myTeamsControllerProvider.notifier).reload();
      } on Object {
        // The save worked; the next load shows the new name.
      }
      return team;
    } on ApiError catch (error) {
      if (_stale(epoch, user.id)) return null;
      state = TeamSettingsState(error: error);
      return null;
    } on Object {
      if (_stale(epoch, user.id)) return null;
      state = const TeamSettingsState(
        error: ApiError(kind: ApiErrorKind.unknown),
      );
      return null;
    }
  }
}

final teamSettingsControllerProvider = NotifierProvider.autoDispose
    .family<TeamSettingsController, TeamSettingsState, String>(
      TeamSettingsController.new,
    );

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/enums/team_purpose.dart';
import 'package:tandem/core/domain/models/team_model.dart';
import 'package:tandem/core/domain/validation/field_validators.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/state/subscriptions_mixin.dart';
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
class TeamSettingsCubit extends Cubit<TeamSettingsState>
    with SubscriptionsMixin<TeamSettingsState> {
  TeamSettingsCubit({
    required this.teamId,
    required TeamRepository repository,
    required AuthCubit authCubit,
    required MyTeamsCubit myTeamsCubit,
  }) : _repository = repository,
       _authCubit = authCubit,
       _myTeamsCubit = myTeamsCubit,
       _lastUserId = authCubit.state.user?.id,
       super(const TeamSettingsState()) {
    track(
      authCubit.stream.listen((auth) {
        final nextUserId = auth.user?.id;
        if (nextUserId == _lastUserId) return;
        _lastUserId = nextUserId;
        _epoch++;
        if (!isClosed) emit(const TeamSettingsState());
      }),
    );
  }

  final String teamId;
  final TeamRepository _repository;
  final AuthCubit _authCubit;
  final MyTeamsCubit _myTeamsCubit;

  String? _lastUserId;
  int _epoch = 0;

  bool _stale(int epoch, String userId) =>
      isClosed || epoch != _epoch || _authCubit.state.user?.id != userId;

  /// Called when the person edits the name.
  void clearMessages() {
    if (state.error == null && state.nameIssue == null) return;
    emit(TeamSettingsState(submitting: state.submitting));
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
      emit(TeamSettingsState(nameIssue: issue));
      return null;
    }
    final user = _authCubit.state.user;
    if (user == null) return null;

    final epoch = _epoch;
    emit(const TeamSettingsState(submitting: true));
    try {
      final team = await _repository.updateTeam(
        userId: user.id,
        teamId: teamId,
        name: name.trim(),
        purpose: purpose,
      );
      if (_stale(epoch, user.id)) return null;
      emit(const TeamSettingsState());
      try {
        await _myTeamsCubit.reload();
      } on Object {
        // The save worked; the next load shows the new name.
      }
      return team;
    } on ApiError catch (error) {
      if (_stale(epoch, user.id)) return null;
      emit(TeamSettingsState(error: error));
      return null;
    } on Object {
      if (_stale(epoch, user.id)) return null;
      emit(
        const TeamSettingsState(error: ApiError(kind: ApiErrorKind.unknown)),
      );
      return null;
    }
  }
}

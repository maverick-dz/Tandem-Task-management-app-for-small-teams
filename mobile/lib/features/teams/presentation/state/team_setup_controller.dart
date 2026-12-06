import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/enums/team_purpose.dart';
import 'package:tandem/core/domain/models/team_with_role_model.dart';
import 'package:tandem/core/domain/validation/field_validators.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/permissions/role.dart';
import 'package:tandem/core/state/subscriptions_mixin.dart';
import 'package:tandem/features/teams/data/team_repository.dart';
import 'package:tandem/features/teams/presentation/state/my_teams_controller.dart';

/// What the team setup screen shows (screen 005).
class TeamSetupState {
  const TeamSetupState({
    this.purpose = TeamPurpose.defaultValue,
    this.submitting = false,
    this.error,
    this.nameIssue,
  });

  final TeamPurpose purpose;
  final bool submitting;

  /// A failure that is not about the name: shown in a banner.
  final ApiError? error;
  final FieldIssue? nameIssue;
}

/// Creates a team, makes it the active one and tells the screen it may move on.
class TeamSetupCubit extends Cubit<TeamSetupState>
    with SubscriptionsMixin<TeamSetupState> {
  TeamSetupCubit({
    required TeamRepository repository,
    required AuthCubit authCubit,
    required ActiveTeamCubit activeTeamCubit,
    required MyTeamsCubit myTeamsCubit,
  }) : _repository = repository,
       _authCubit = authCubit,
       _activeTeamCubit = activeTeamCubit,
       _myTeamsCubit = myTeamsCubit,
       _lastUserId = authCubit.state.user?.id,
       super(const TeamSetupState()) {
    track(
      authCubit.stream.listen((auth) {
        final nextUserId = auth.user?.id;
        if (nextUserId == _lastUserId) return;
        _lastUserId = nextUserId;
        _epoch++;
        if (!isClosed) emit(const TeamSetupState());
      }),
    );
  }

  final TeamRepository _repository;
  final AuthCubit _authCubit;
  final ActiveTeamCubit _activeTeamCubit;
  final MyTeamsCubit _myTeamsCubit;

  String? _lastUserId;
  int _epoch = 0;

  TeamSetupState _next({
    bool submitting = false,
    ApiError? error,
    FieldIssue? nameIssue,
  }) => TeamSetupState(
    purpose: state.purpose,
    submitting: submitting,
    error: error,
    nameIssue: nameIssue,
  );

  bool _stale(int epoch, String userId) =>
      isClosed || epoch != _epoch || _authCubit.state.user?.id != userId;

  void selectPurpose(TeamPurpose purpose) {
    if (state.submitting) return;
    emit(TeamSetupState(purpose: purpose));
  }

  /// Called when the person edits the name.
  void clearMessages() {
    if (state.error == null && state.nameIssue == null) return;
    emit(_next(submitting: state.submitting));
  }

  /// Returns the new team when it was created and made active, or null when
  /// nothing happened (invalid name, already submitting, failure, or a stale
  /// answer). Failures are in [TeamSetupState.error].
  Future<TeamWithRole?> submit({required String name}) async {
    if (state.submitting) return null;

    final issue = validateTeamName(name);
    if (issue != null) {
      emit(_next(nameIssue: issue));
      return null;
    }
    final user = _authCubit.state.user;
    if (user == null) return null;

    final epoch = _epoch;
    emit(_next(submitting: true));
    try {
      final team = await _repository.createTeam(
        userId: user.id,
        name: name.trim(),
        purpose: state.purpose,
      );
      if (_stale(epoch, user.id)) return null;

      // The team exists now, so a failed reload must not make the person
      // create it twice: fall back to what the creator is, an Admin of one.
      var created = TeamWithRole(team: team, role: Role.admin, memberCount: 1);
      try {
        final teams = await _repository.listMyTeams(userId: user.id);
        if (_stale(epoch, user.id)) return null;
        for (final candidate in teams) {
          if (candidate.id == team.id) created = candidate;
        }
      } on Object {
        if (_stale(epoch, user.id)) return null;
      }

      _activeTeamCubit.select(created);
      unawaited(_myTeamsCubit.load());
      emit(_next());
      return created;
    } on ApiError catch (error) {
      if (_stale(epoch, user.id)) return null;
      emit(_next(error: error));
      return null;
    } on Object {
      if (_stale(epoch, user.id)) return null;
      emit(_next(error: const ApiError(kind: ApiErrorKind.unknown)));
      return null;
    }
  }
}

import 'dart:async';

import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/models/alert_view_model.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/state/load_cubit.dart';
import 'package:tandem/features/notifications/data/alerts_repository.dart';

/// What the Alerts screen shows: the alerts, newest first, and the ids of the
/// teams the person is in now.
class AlertsState {
  const AlertsState({required this.alerts, required this.teamIds});

  const AlertsState.empty()
    : alerts = const <AlertView>[],
      teamIds = const <String>{};

  final List<AlertView> alerts;
  final Set<String> teamIds;

  bool get hasUnread => alerts.any((a) => !a.isRead);

  /// A team chip is only useful when the person has to tell teams apart.
  bool get showTeamChip => teamIds.length >= 2;
}

/// The alerts of the signed-in person.
///
/// It restarts when the account changes, so one account never sees another's
/// alerts. Every load takes a ticket: an answer that arrives after a newer
/// load, a sign-out or an account change is dropped. There are no optimistic
/// updates: after a change the list is loaded again.
class AlertsCubit extends LoadCubit<AlertsState> {
  AlertsCubit({
    required AlertsRepository repository,
    required AuthCubit authCubit,
  }) : _repository = repository,
       _authCubit = authCubit,
       _lastUserId = authCubit.state.user?.id {
    track(
      authCubit.stream.listen((auth) {
        final nextUserId = auth.user?.id;
        if (nextUserId == _lastUserId) return;
        _lastUserId = nextUserId;
        if (!isClosed) unawaited(restart());
      }),
    );
    unawaited(load());
  }

  final AlertsRepository _repository;
  final AuthCubit _authCubit;
  String? _lastUserId;

  String? get _userId => _authCubit.state.user?.id;

  @override
  Future<AlertsState> fetch() async {
    final userId = _userId;
    if (userId == null) return const AlertsState.empty();
    final results = await Future.wait<Object>(<Future<Object>>[
      _repository.listAlerts(userId: userId),
      _repository.listMyTeamIds(userId: userId),
    ]);
    return AlertsState(
      alerts: results[0] as List<AlertView>,
      teamIds: results[1] as Set<String>,
    );
  }

  /// Marks one alert as read, then loads again. Throws `ApiError` when the
  /// change itself fails. A failed reload afterwards is ignored: the next
  /// refresh puts it right.
  Future<void> markRead(String alertId) async {
    final userId = _userId;
    if (userId == null) return;
    try {
      await _repository.markRead(userId: userId, alertId: alertId);
    } on ApiError catch (error) {
      // The alert is gone: show the list as it really is.
      if (error.kind == ApiErrorKind.notFound && !isClosed) {
        await reloadQuietly();
      }
      rethrow;
    }
    if (!isClosed) await reloadQuietly();
  }

  /// Marks every alert as read, then loads again. Same error rules as
  /// [markRead].
  Future<void> markAllRead() async {
    final userId = _userId;
    if (userId == null) return;
    await _repository.markAllRead(userId: userId);
    if (!isClosed) await reloadQuietly();
  }
}

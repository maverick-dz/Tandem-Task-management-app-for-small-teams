import 'package:tandem/core/domain/models/alert_view_model.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/core/mock/records/notification_record.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/features/notifications/data/alerts_repository.dart';

/// The caller is unknown or no longer active.
const ApiError _unauthenticated = ApiError(
  kind: ApiErrorKind.unauthenticated,
  code: 'UNAUTHENTICATED',
  statusCode: 401,
);

/// [AlertsRepository] on the in-memory [MockStore].
///
/// Order inside each operation: the simulated network first, then who is
/// asking, then the real work.
///
/// The team name and the actor name are joined here. Both can be missing, and
/// the screen must cope: a team that is archived or deleted has no name (the
/// alert stays), and an actor who is gone or whose account was soft-deleted
/// has none either, so the screen shows "Someone".
class MockAlertsRepository implements AlertsRepository {
  MockAlertsRepository({
    required MockStore store,
    required MockControls controls,
  }) : _store = store,
       _controls = controls;

  final MockStore _store;
  final MockControls _controls;

  @override
  Future<List<AlertView>> listAlerts({required String userId}) async {
    await _controls.simulate();
    _requireActiveUser(userId);
    return <AlertView>[
      for (final record in _store.notificationsOf(userId)) _toView(record),
    ];
  }

  @override
  Future<void> markRead({
    required String userId,
    required String alertId,
  }) async {
    await _controls.simulate();
    _requireActiveUser(userId);
    _store.markRead(userId, alertId);
  }

  @override
  Future<void> markAllRead({required String userId}) async {
    await _controls.simulate();
    _requireActiveUser(userId);
    _store.markAllRead(userId);
  }

  @override
  Future<Set<String>> listMyTeamIds({required String userId}) async {
    await _controls.simulate();
    _requireActiveUser(userId);
    return <String>{for (final entry in _store.teamsOf(userId)) entry.team.id};
  }

  void _requireActiveUser(String userId) {
    final user = _store.findUser(userId);
    if (user == null || !user.isActive) throw _unauthenticated;
  }

  AlertView _toView(NotificationRecord record) {
    final teamId = record.teamId;
    final actorId = record.actorId;
    final actor = actorId == null ? null : _store.findUser(actorId);
    return AlertView(
      id: record.id,
      type: record.type,
      createdAt: record.createdAt,
      readAt: record.readAt,
      teamId: teamId,
      teamName: teamId == null ? null : _store.findTeam(teamId)?.name,
      taskId: record.taskId,
      actorName: actor != null && actor.isActive ? actor.fullName : null,
    );
  }
}

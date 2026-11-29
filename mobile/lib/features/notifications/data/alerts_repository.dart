import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tandem/core/domain/models/alert_view_model.dart';
import 'package:tandem/core/mock/mock_providers.dart';
import 'package:tandem/features/notifications/data/mock_alerts_repository.dart';

/// Everything the Alerts screen needs. Every failure is an `ApiError`.
///
/// Every method acts for [userId], the signed-in person. The caller passes it
/// (it comes from `AuthState`), as in `TeamRepository`.
///
/// There is no delete and no mark-unread: neither is in the spec. An alert is
/// unread while its `read_at` is empty.
abstract interface class AlertsRepository {
  /// The alerts of [userId] from all of their teams, newest first.
  Future<List<AlertView>> listAlerts({required String userId});

  /// Marks one alert as read. Reading it again changes nothing. Throws
  /// `notFound` for an unknown alert and for one that belongs to somebody else.
  Future<void> markRead({required String userId, required String alertId});

  /// Marks every unread alert of [userId] as read.
  Future<void> markAllRead({required String userId});

  /// The ids of the teams [userId] is in now (archived and deleted teams are
  /// left out). The Alerts screen uses it to decide whether to show a team
  /// chip (two or more teams) and whether a tapped alert can still open its
  /// team. It is here, and not in the teams feature, because features must
  /// not import each other.
  Future<Set<String>> listMyTeamIds({required String userId});
}

/// The prototype uses the in-memory mock.
final alertsRepositoryProvider = Provider<AlertsRepository>(
  (ref) => MockAlertsRepository(
    store: ref.watch(mockStoreProvider),
    controls: ref.watch(mockControlsProvider),
  ),
);

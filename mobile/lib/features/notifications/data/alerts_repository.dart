import 'package:tandem/core/config/app_config.dart';
import 'package:tandem/core/domain/models/alert_view_model.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/features/notifications/data/cached_alerts_repository.dart';
import 'package:tandem/features/notifications/data/mock_alerts_repository.dart';

/// Everything the Alerts screen needs. Every failure is an `ApiError`.
abstract interface class AlertsRepository {
  static AlertsRepository? _instance;

  /// Returns the singleton [AlertsRepository] based on
  /// [AppConfig.useMockAlerts].
  static AlertsRepository getInstance() => _instance ??= AppConfig.useMockAlerts
      ? MockAlertsRepository(
          store: MockStore.shared(),
          controls: MockControls.fromEnvironment(),
        )
      : AlertsCachedRepo();

  /// Replaces the singleton for tests.
  static void setInstance(AlertsRepository instance) {
    _instance = instance;
  }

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

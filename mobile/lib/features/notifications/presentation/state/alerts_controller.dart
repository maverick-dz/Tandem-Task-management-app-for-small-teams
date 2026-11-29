import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/models/alert_view_model.dart';
import 'package:tandem/core/network/api_error.dart';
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
/// It rebuilds when the account changes, so one account never sees another's
/// alerts. Every load takes a ticket: an answer that arrives after a newer
/// load, a sign-out or an account change is dropped. There are no optimistic
/// updates: after a change the list is loaded again.
class AlertsController extends AsyncNotifier<AlertsState> {
  int _epoch = 0;
  int _ticket = 0;

  String? get _userId => ref.read(signedInUserProvider)?.id;

  @override
  Future<AlertsState> build() async {
    final userId = ref.watch(signedInUserProvider.select((u) => u?.id));
    _epoch++;
    _ticket++;
    if (userId == null) return const AlertsState.empty();
    return _fetch(userId);
  }

  Future<AlertsState> _fetch(String userId) async {
    final repository = ref.read(alertsRepositoryProvider);
    final results = await Future.wait<Object>(<Future<Object>>[
      repository.listAlerts(userId: userId),
      repository.listMyTeamIds(userId: userId),
    ]);
    return AlertsState(
      alerts: results[0] as List<AlertView>,
      teamIds: results[1] as Set<String>,
    );
  }

  /// Loads again (pull to refresh, and after a change). Throws `ApiError` on
  /// failure and leaves the current list as it was. An answer that is out of
  /// date is returned but not applied.
  Future<AlertsState> reload() async {
    final userId = _userId;
    if (userId == null) return const AlertsState.empty();
    final epoch = _epoch;
    final ticket = ++_ticket;
    final fresh = await _fetch(userId);
    if (!ref.mounted ||
        epoch != _epoch ||
        ticket != _ticket ||
        _userId != userId) {
      return fresh;
    }
    state = AsyncData<AlertsState>(fresh);
    return fresh;
  }

  /// Marks one alert as read, then loads again. Throws `ApiError` when the
  /// change itself fails. A failed reload afterwards is ignored: the next
  /// refresh puts it right.
  Future<void> markRead(String alertId) async {
    final userId = _userId;
    if (userId == null) return;
    final repository = ref.read(alertsRepositoryProvider);
    try {
      await repository.markRead(userId: userId, alertId: alertId);
    } on ApiError catch (error) {
      // The alert is gone: show the list as it really is.
      if (error.kind == ApiErrorKind.notFound) await _reloadQuietly();
      rethrow;
    }
    await _reloadQuietly();
  }

  /// Marks every alert as read, then loads again. Same error rules as
  /// [markRead].
  Future<void> markAllRead() async {
    final userId = _userId;
    if (userId == null) return;
    await ref.read(alertsRepositoryProvider).markAllRead(userId: userId);
    await _reloadQuietly();
  }

  Future<void> _reloadQuietly() async {
    try {
      await reload();
    } on Object {
      // Keep what is on screen.
    }
  }
}

/// No automatic retry (Riverpod 3 retries by default): the screen has its own
/// "Try again" button.
final alertsControllerProvider =
    AsyncNotifierProvider<AlertsController, AlertsState>(
      AlertsController.new,
      retry: (_, _) => null,
    );

/// "Now" for relative times. Tests override it. Alerts store UTC times, so
/// the difference is the same in every time zone.
final alertsNowProvider = Provider<DateTime Function()>(
  (ref) =>
      () => DateTime.now().toUtc(),
);

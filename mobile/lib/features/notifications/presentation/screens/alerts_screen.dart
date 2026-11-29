import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tandem/core/domain/models/alert_view_model.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/network/error_messages.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/theme/app_colors.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';
import 'package:tandem/core/widgets/empty_state.dart';
import 'package:tandem/core/widgets/loading_skeleton.dart';
import 'package:tandem/features/notifications/presentation/state/alert_target.dart';
import 'package:tandem/features/notifications/presentation/state/alerts_controller.dart';
import 'package:tandem/features/notifications/presentation/widgets/alert_row.dart';
import 'package:tandem/features/notifications/presentation/widgets/alerts_load_error.dart';
import 'package:tandem/features/notifications/presentation/widgets/alerts_page.dart';
import 'package:tandem/features/notifications/presentation/widgets/alerts_snack.dart';

/// Screen 012 (Arabic: 096), and 028 (097) when there is nothing.
///
/// The alerts of every team of the signed-in person, newest first, in two
/// groups: today and earlier. Tapping one marks it read and, when there is a
/// place to go, opens it. "Mark all as read" sits above the list. There is no
/// delete and no "mark as unread".
///
/// Pull to refresh loads again. If a refresh fails, the list on screen stays
/// and a short message says so.
class AlertsScreen extends ConsumerStatefulWidget {
  const AlertsScreen({super.key});

  @override
  ConsumerState<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends ConsumerState<AlertsScreen> {
  /// A change is in flight: further taps are ignored until it ends.
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // Opening the screen again shows what arrived since. Only when a list is
    // already there: the first load is the provider's own, and a failed first
    // load must stay a failure that the person can retry.
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshQuietly());
  }

  Future<void> _refreshQuietly() async {
    if (!mounted || !ref.read(alertsControllerProvider).hasValue) return;
    try {
      await ref.read(alertsControllerProvider.notifier).reload();
    } on Object {
      // Keep showing what is already loaded.
    }
  }

  Future<void> _pullToRefresh() async {
    try {
      await ref.read(alertsControllerProvider.notifier).reload();
    } on ApiError catch (error) {
      if (!mounted) return;
      showAlertsSnack(context, apiErrorMessage(context.l10n, error));
    }
  }

  Future<void> _markAll() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(alertsControllerProvider.notifier).markAllRead();
    } on ApiError catch (error) {
      if (mounted) {
        showAlertsSnack(context, apiErrorMessage(context.l10n, error));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _open(AlertView alert) async {
    if (_busy) return;
    setState(() => _busy = true);
    var marked = true;
    try {
      if (!alert.isRead) {
        await ref.read(alertsControllerProvider.notifier).markRead(alert.id);
      }
    } on ApiError catch (error) {
      marked = false;
      if (mounted) {
        showAlertsSnack(context, apiErrorMessage(context.l10n, error));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (!marked || !mounted) return;
    final teamIds =
        ref.read(alertsControllerProvider).value?.teamIds ?? const <String>{};
    final target = alertTarget(alert, teamIds);
    if (target != null) await context.push<void>(target);
  }

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(RouteNames.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final async = ref.watch(alertsControllerProvider);

    return AlertsPage(
      title: l10n.notifications_alertsTitle,
      onBack: _goBack,
      child: async.when(
        loading: () =>
            ListView(children: const <Widget>[LoadingSkeleton(rows: 4)]),
        error: (error, _) => AlertsLoadError(
          message: error is ApiError ? apiErrorMessage(l10n, error) : null,
          onRetry: () => ref.invalidate(alertsControllerProvider),
        ),
        data: (data) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: _MarkAllButton(
                onTap: data.hasUnread && !_busy ? _markAll : null,
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _pullToRefresh,
                child: data.alerts.isEmpty
                    ? const _AlertsAllCaughtUp()
                    : _AlertsList(data: data, onOpen: _open),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Mark all as read": a link in the design (screen 012). Disabled, not
/// hidden, when nothing is unread, so the header does not jump.
class _MarkAllButton extends StatelessWidget {
  const _MarkAllButton({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final label = context.l10n.notifications_alertsMarkAllRead;
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        key: const ValueKey<String>('alerts-mark-all'),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSpacing.minTap,
            minWidth: AppSpacing.minTap,
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacing.xs,
            ),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: context.type
                    .label(
                      color: enabled ? AppColors.accentDeep : AppColors.muted,
                    )
                    .copyWith(decoration: TextDecoration.underline),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The alerts in two groups. A group with nothing in it has no heading.
class _AlertsList extends ConsumerWidget {
  const _AlertsList({required this.data, required this.onOpen});

  final AlertsState data;
  final void Function(AlertView alert) onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final now = ref.watch(alertsNowProvider)();
    bool isToday(AlertView a) {
      final local = a.createdAt.toLocal();
      final today = now.toLocal();
      return local.year == today.year &&
          local.month == today.month &&
          local.day == today.day;
    }

    final today = data.alerts.where(isToday).toList();
    final earlier = data.alerts.where((a) => !isToday(a)).toList();

    Widget row(AlertView alert) => Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AppSpacing.sm),
      child: AlertRow(
        key: ValueKey<String>('alert-row-${alert.id}'),
        alert: alert,
        now: now,
        showTeamChip: data.showTeamChip,
        onTap: () => onOpen(alert),
      ),
    );

    return ListView(
      key: const ValueKey<String>('alerts-list'),
      physics: const AlwaysScrollableScrollPhysics(),
      children: <Widget>[
        if (today.isNotEmpty) ...<Widget>[
          _SectionHeading(l10n.notifications_alertsSectionToday),
          for (final alert in today) row(alert),
        ],
        if (earlier.isNotEmpty) ...<Widget>[
          _SectionHeading(l10n.notifications_alertsSectionEarlier),
          for (final alert in earlier) row(alert),
        ],
      ],
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        top: AppSpacing.xs,
        bottom: AppSpacing.xs,
      ),
      child: Semantics(
        header: true,
        child: Text(text, style: context.type.label()),
      ),
    );
  }
}

/// Screen 028 (Arabic 097): nothing yet.
///
/// A feature-private stand-in for N's `AlertsEmptyView`, which is still an
/// empty file (contract U-07). When N's widget lands, replace this class by
/// it. It scrolls so that pull to refresh works on an empty list too.
class _AlertsAllCaughtUp extends StatelessWidget {
  const _AlertsAllCaughtUp();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return LayoutBuilder(
      builder: (context, box) => ListView(
        key: const ValueKey<String>('alerts-empty'),
        physics: const AlwaysScrollableScrollPhysics(),
        children: <Widget>[
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: EmptyState(
              title: l10n.notifications_alertsEmptyTitle,
              body: l10n.notifications_alertsEmptyBody,
            ),
          ),
        ],
      ),
    );
  }
}

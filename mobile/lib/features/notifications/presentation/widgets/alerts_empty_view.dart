import 'package:flutter/material.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/widgets/empty_state.dart';

/// Screen 028 (Arabic 097): N-owned empty state plugged into R's Alerts screen.
///
/// Scrolls inside a [LayoutBuilder] so pull-to-refresh still works when empty.
class AlertsEmptyView extends StatelessWidget {
  const AlertsEmptyView({super.key});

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

import 'package:flutter/material.dart';

import '../../../tasks/presentation/widgets/task_ui.dart';

/// N-owned empty state to be placed inside R's Alerts screen when there are no
/// unread or historical notifications to show.
class AlertsEmptyView extends StatelessWidget {
  const AlertsEmptyView({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 35),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 66,
              height: 66,
              decoration: const BoxDecoration(color: TandemColors.greenPale, shape: BoxShape.circle),
              child: const Icon(Icons.notifications_none, color: TandemColors.greenDark, size: 29),
            ),
            const SizedBox(height: 15),
            const Text(
              'You’re all caught up',
              textAlign: TextAlign.center,
              style: TextStyle(color: TandemColors.ink, fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 7),
            const Text(
              'New task assignments and reminders will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: TandemColors.muted, fontSize: 11, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}

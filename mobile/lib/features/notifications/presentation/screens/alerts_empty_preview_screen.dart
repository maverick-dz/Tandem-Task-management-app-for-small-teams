import 'package:flutter/material.dart';

import '../widgets/alerts_empty_view.dart';
import '../../../tasks/presentation/widgets/task_ui.dart';

class AlertsEmptyPreviewScreen extends StatelessWidget {
  const AlertsEmptyPreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TandemColors.background,
      appBar: AppBar(
        backgroundColor: TandemColors.background,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.chevron_left, color: TandemColors.ink),
        ),
        title: const Text('Alerts', style: TextStyle(color: TandemColors.ink, fontSize: 16, fontWeight: FontWeight.w800)),
        centerTitle: true,
      ),
      body: const AlertsEmptyView(),
    );
  }
}

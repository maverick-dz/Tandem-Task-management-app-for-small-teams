import 'package:flutter/material.dart';

import '../../../tasks/presentation/widgets/task_ui.dart';

/// Empty dashboard state shown immediately after a new team is created.
/// Team creation and invitations are owned by R; this screen only presents
/// N's dashboard-empty state and calls the provided task callback.
class NewTeamDashboardScreen extends StatelessWidget {
  const NewTeamDashboardScreen({
    super.key,
    this.teamName = 'Studio 4 Capstone',
    required this.onNewTask,
    this.onTabSelected,
  });

  final String teamName;
  final VoidCallback onNewTask;
  final ValueChanged<int>? onTabSelected;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TandemColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 13, 16, 18),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(teamName, style: const TextStyle(color: TandemColors.ink, fontSize: 17, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 3),
                      const Text('Your team is ready', style: TextStyle(color: TandemColors.muted, fontSize: 10)),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.close, color: TandemColors.ink),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TandemPanel(
              padding: const EdgeInsets.all(13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Text('Team progress', style: TextStyle(color: TandemColors.ink, fontSize: 12)),
                      Spacer(),
                      Text('0 of 0', style: TextStyle(color: TandemColors.muted, fontSize: 10)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: const LinearProgressIndicator(
                      value: 0,
                      minHeight: 7,
                      backgroundColor: TandemColors.greenPale,
                      color: TandemColors.green,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text('No tasks yet', style: TextStyle(color: TandemColors.muted, fontSize: 10)),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
              decoration: BoxDecoration(
                color: TandemColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: TandemColors.border),
              ),
              child: Column(
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: const BoxDecoration(color: TandemColors.greenPale, shape: BoxShape.circle),
                    child: const Icon(Icons.task_alt, size: 32, color: TandemColors.greenDark),
                  ),
                  const SizedBox(height: 15),
                  const Text(
                    'Your first task starts here',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: TandemColors.ink, fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 7),
                  const Text(
                    'Add a task, choose who owns it, and set a date. Everyone on the team will see it.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: TandemColors.muted, fontSize: 11, height: 1.5),
                  ),
                  const SizedBox(height: 17),
                  SizedBox(
                    width: 155,
                    child: PrimaryActionButton(
                      label: 'Create first task',
                      icon: Icons.add,
                      onPressed: onNewTask,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: () => onTabSelected?.call(1),
              icon: const Icon(Icons.format_list_bulleted, size: 17),
              label: const Text('Go to tasks'),
              style: OutlinedButton.styleFrom(
                foregroundColor: TandemColors.greenDark,
                side: const BorderSide(color: TandemColors.border),
                minimumSize: const Size.fromHeight(44),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _NewTeamNavigation(onSelected: onTabSelected),
    );
  }
}

class _NewTeamNavigation extends StatelessWidget {
  const _NewTeamNavigation({this.onSelected});
  final ValueChanged<int>? onSelected;

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.home_outlined, 'Home'),
      (Icons.format_list_bulleted, 'Tasks'),
      (Icons.bar_chart_outlined, 'Progress'),
      (Icons.people_outline, 'Team'),
    ];
    return Container(
      decoration: const BoxDecoration(color: TandemColors.greenPale, border: Border(top: BorderSide(color: TandemColors.border))),
      padding: const EdgeInsets.fromLTRB(7, 6, 7, 7),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: InkWell(
                  onTap: onSelected == null ? null : () => onSelected!(i),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(items[i].$1, size: 18, color: i == 0 ? TandemColors.greenDark : TandemColors.muted),
                      const SizedBox(height: 2),
                      Text(items[i].$2, style: TextStyle(fontSize: 9, color: i == 0 ? TandemColors.greenDark : TandemColors.muted)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../data/dashboard_models.dart';
import '../../data/dashboard_repository.dart';

class TeamDashboardScreen extends StatefulWidget {
  const TeamDashboardScreen({
    super.key,
    required this.repository,
    required this.onNewTask,
    this.onTabSelected,
    this.onOpenProfile,
    this.onPreviewNewTeam,
    this.onOpenAlertsEmpty,
  });

  final DashboardRepository repository;
  final VoidCallback onNewTask;
  final ValueChanged<int>? onTabSelected;
  final VoidCallback? onOpenProfile;
  final VoidCallback? onPreviewNewTeam;
  final VoidCallback? onOpenAlertsEmpty;

  @override
  State<TeamDashboardScreen> createState() => _TeamDashboardScreenState();
}

class _TeamDashboardScreenState extends State<TeamDashboardScreen> {
  late Future<DashboardSummary> _summaryFuture;

  @override
  void initState() {
    super.initState();
    _summaryFuture = widget.repository.getSummary();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _DashboardColors.background,
      body: SafeArea(
        child: FutureBuilder<DashboardSummary>(
          future: _summaryFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: _DashboardColors.green));
            }
            if (snapshot.hasError || !snapshot.hasData) {
              return Center(child: TextButton(onPressed: () => setState(() => _summaryFuture = widget.repository.getSummary()), child: const Text('Could not load dashboard. Retry')));
            }
            final summary = snapshot.data!;
            final percent = summary.totalTasks == 0 ? 0 : summary.completedTasks / summary.totalTasks;
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 9, 16, 17),
              children: [
                Row(children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(summary.teamName, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: _DashboardColors.ink)),
                    const SizedBox(height: 2),
                    Text(_todayLabel(), style: const TextStyle(fontSize: 10, color: _DashboardColors.muted)),
                  ])),
                  if (widget.onOpenProfile != null || widget.onPreviewNewTeam != null || widget.onOpenAlertsEmpty != null)
                    PopupMenuButton<String>(
                    icon: const Icon(Icons.more_horiz, color: _DashboardColors.ink),
                    color: _DashboardColors.surface,
                    onSelected: (value) {
                      if (value == 'profile') widget.onOpenProfile?.call();
                      if (value == 'new_team') widget.onPreviewNewTeam?.call();
                      if (value == 'alerts') widget.onOpenAlertsEmpty?.call();
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'profile', child: Text('Profile and settings')),
                      PopupMenuItem(value: 'new_team', child: Text('Preview new-team dashboard')),
                      PopupMenuItem(value: 'alerts', child: Text('Preview alerts empty state')),
                    ],
                  ),
                ]),
                const SizedBox(height: 12),
                _DashboardCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text('${summary.completedTasks} of ${summary.totalTasks} tasks done', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: _DashboardColors.ink))),
                      Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: _DashboardColors.greenLight, borderRadius: BorderRadius.circular(16)), child: Text('${(percent * 100).round()}%', style: const TextStyle(fontSize: 10, color: _DashboardColors.greenDark, fontWeight: FontWeight.w700))),
                    ]),
                    const SizedBox(height: 10),
                    ClipRRect(borderRadius: BorderRadius.circular(30), child: LinearProgressIndicator(value: percent.toDouble(), minHeight: 7, backgroundColor: _DashboardColors.greenPale, color: _DashboardColors.green)),
                    const SizedBox(height: 9),
                    Row(children: [
                      Text('${summary.totalTasks - summary.completedTasks} still open', style: const TextStyle(fontSize: 10, color: _DashboardColors.muted)),
                      const Spacer(),
                      if (summary.overdueTasks > 0) Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4), decoration: BoxDecoration(color: _DashboardColors.overdue, borderRadius: BorderRadius.circular(14)), child: Text('${summary.overdueTasks} overdue', style: const TextStyle(fontSize: 9, color: _DashboardColors.muted))),
                    ]),
                  ]),
                ),
                const SizedBox(height: 17),
                Row(children: [
                  const Text('Due next', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _DashboardColors.ink)),
                  const Spacer(),
                  TextButton(onPressed: () => widget.onTabSelected?.call(1), style: TextButton.styleFrom(foregroundColor: _DashboardColors.greenDark, padding: EdgeInsets.zero, minimumSize: Size.zero), child: const Text('See all', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, decoration: TextDecoration.underline))),
                ]),
                const SizedBox(height: 7),
                ...summary.dueNext.map((task) => _DueTaskCard(task: task)),
                const SizedBox(height: 5),
                const Text('Who has what', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _DashboardColors.ink)),
                const SizedBox(height: 14),
                Row(children: summary.members.map((member) => Expanded(child: Column(children: [
                  _MemberAvatar(name: member.name, size: 35),
                  const SizedBox(height: 4),
                  Text(member.name, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: _DashboardColors.ink)),
                  const SizedBox(height: 4),
                  Text('${member.openTasks} open', style: const TextStyle(fontSize: 9, color: _DashboardColors.muted)),
                ]))).toList()),
                const SizedBox(height: 24),
                Align(alignment: Alignment.centerRight, child: SizedBox(width: 116, child: _PrimaryButton(label: 'New task', icon: Icons.add, onTap: widget.onNewTask))),
              ],
            );
          },
        ),
      ),
      bottomNavigationBar: _DashboardBottomNavigation(selectedIndex: 0, onSelected: widget.onTabSelected),
    );
  }

  String _todayLabel() {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final now = DateTime.now();
    return '${weekdays[now.weekday - 1]} ${now.day} ${months[now.month - 1]}';
  }
}

class _DueTaskCard extends StatelessWidget {
  const _DueTaskCard({required this.task});
  final DashboardTaskPreview task;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
        decoration: BoxDecoration(color: _DashboardColors.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: _DashboardColors.border)),
        child: Row(children: [
          _MemberAvatar(name: task.assigneeName, size: 27),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(task.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _DashboardColors.ink)),
            const SizedBox(height: 3),
            Text('${task.assigneeName}, due ${_relativeDue(task.dueAt)}', style: const TextStyle(fontSize: 10, color: _DashboardColors.muted)),
          ])),
          Container(width: 1, height: 30, margin: const EdgeInsets.symmetric(horizontal: 8), color: _DashboardColors.border),
          SizedBox(width: 47, child: Text(_shortDate(task.dueAt), textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, color: _DashboardColors.ink))),
        ]),
      ),
    );
  }

  String _relativeDue(DateTime date) {
    final difference = DateTime(date.year, date.month, date.day).difference(DateTime.now()).inDays;
    if (difference == 1) return 'due tomorrow';
    if (difference == 0) return 'due today';
    if (difference < 0) return 'overdue';
    return 'due in $difference days';
  }

  String _shortDate(DateTime date) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return '${days[date.weekday - 1]} ${date.day}';
  }
}

class _DashboardCard extends StatelessWidget {
  const _DashboardCard({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(color: _DashboardColors.surface, borderRadius: BorderRadius.circular(13), border: Border.all(color: _DashboardColors.border), boxShadow: const [BoxShadow(color: Color(0x120E3426), blurRadius: 13, offset: Offset(0, 5))]),
        child: child,
      );
}

class _MemberAvatar extends StatelessWidget {
  const _MemberAvatar({required this.name, this.size = 30});
  final String name;
  final double size;
  @override
  Widget build(BuildContext context) {
    final color = switch (name.toLowerCase()) {
      'lina' => _DashboardColors.pink,
      'omar' => _DashboardColors.blue,
      'sara' => _DashboardColors.yellow,
      'yacine' => _DashboardColors.lavender,
      _ => _DashboardColors.greenLight,
    };
    return Container(width: size, height: size, alignment: Alignment.center, decoration: BoxDecoration(color: color, shape: BoxShape.circle), child: Text(name.isEmpty ? '?' : name.substring(0, 1).toUpperCase(), style: TextStyle(fontSize: size * .38, fontWeight: FontWeight.w800, color: _DashboardColors.ink)));
  }
}

class _CircleIcon extends StatelessWidget {
  const _CircleIcon({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(color: _DashboardColors.surface, shape: const CircleBorder(side: BorderSide(color: _DashboardColors.border)), child: InkWell(onTap: onTap, customBorder: const CircleBorder(), child: SizedBox(width: 40, height: 40, child: Icon(icon, size: 19, color: _DashboardColors.ink))));
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({required this.label, required this.icon, required this.onTap});
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => SizedBox(height: 45, child: ElevatedButton.icon(onPressed: onTap, icon: Icon(icon, size: 17), label: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)), style: ElevatedButton.styleFrom(backgroundColor: _DashboardColors.green, foregroundColor: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)))));
}

class _DashboardBottomNavigation extends StatelessWidget {
  const _DashboardBottomNavigation({required this.selectedIndex, this.onSelected});
  final int selectedIndex;
  final ValueChanged<int>? onSelected;
  @override
  Widget build(BuildContext context) {
    const items = [(Icons.home_outlined, 'Home'), (Icons.format_list_bulleted, 'Tasks'), (Icons.bar_chart_outlined, 'Progress'), (Icons.people_outline, 'Team')];
    return Container(
      decoration: const BoxDecoration(color: _DashboardColors.greenPale, border: Border(top: BorderSide(color: _DashboardColors.border))),
      padding: const EdgeInsets.fromLTRB(7, 6, 7, 7),
      child: SafeArea(top: false, child: Row(children: [
        for (var i = 0; i < items.length; i++) Expanded(child: InkWell(
          onTap: onSelected == null ? null : () => onSelected!(i),
          borderRadius: BorderRadius.circular(12),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), decoration: BoxDecoration(color: selectedIndex == i ? _DashboardColors.greenLight : Colors.transparent, borderRadius: BorderRadius.circular(20)), child: Icon(items[i].$1, size: 18, color: selectedIndex == i ? _DashboardColors.greenDark : _DashboardColors.muted)),
            const SizedBox(height: 2),
            Text(items[i].$2, style: TextStyle(fontSize: 9, fontWeight: selectedIndex == i ? FontWeight.w700 : FontWeight.w500, color: selectedIndex == i ? _DashboardColors.greenDark : _DashboardColors.muted)),
          ]),
        )),
      ])),
    );
  }
}

class _DashboardColors {
  static const background = Color(0xFFF8F6EF);
  static const surface = Color(0xFFFFFEF7);
  static const border = Color(0xFFD7DDCE);
  static const ink = Color(0xFF182923);
  static const muted = Color(0xFF6B7972);
  static const green = Color(0xFF00784F);
  static const greenDark = Color(0xFF006B47);
  static const greenLight = Color(0xFFB7E9D1);
  static const greenPale = Color(0xFFE6F6EB);
  static const overdue = Color(0xFFE4E2DC);
  static const pink = Color(0xFFF1BFC1);
  static const blue = Color(0xFFAADCE6);
  static const yellow = Color(0xFFF0E6AE);
  static const lavender = Color(0xFFC5CFF0);
}

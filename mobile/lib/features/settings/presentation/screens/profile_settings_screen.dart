import 'package:flutter/material.dart';

import '../../../tasks/presentation/widgets/task_ui.dart';

class ProfileSettingsScreen extends StatefulWidget {
  const ProfileSettingsScreen({super.key});

  @override
  State<ProfileSettingsScreen> createState() => _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends State<ProfileSettingsScreen> {
  bool _assignedToMe = true;
  bool _deadlineReminders = true;
  bool _overdueAlerts = true;
  String _defaultReminder = '1 day before';
  String _language = 'English';

  Future<void> _showLocalAction(String title, String message) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: TandemColors.surface,
        title: Text(title, style: const TextStyle(color: TandemColors.ink)),
        content: Text(message, style: const TextStyle(color: TandemColors.muted)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  Future<void> _chooseReminder() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: TandemColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Default reminder', style: TextStyle(color: TandemColors.ink, fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 9),
              for (final option in ['On the day', '1 day before', '1 hour before'])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(option, style: const TextStyle(color: TandemColors.ink, fontSize: 13)),
                  trailing: option == _defaultReminder
                      ? const Icon(Icons.check, color: TandemColors.green)
                      : null,
                  onTap: () => Navigator.of(context).pop(option),
                ),
            ],
          ),
        ),
      ),
    );
    if (selected != null) setState(() => _defaultReminder = selected);
  }

  Future<void> _chooseLanguage() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: TandemColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Language', style: TextStyle(color: TandemColors.ink, fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 9),
              for (final option in ['English', 'Français', 'العربية'])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(option, style: const TextStyle(color: TandemColors.ink, fontSize: 13)),
                  trailing: option == _language
                      ? const Icon(Icons.check, color: TandemColors.green)
                      : null,
                  onTap: () => Navigator.of(context).pop(option),
                ),
            ],
          ),
        ),
      ),
    );
    if (selected != null) setState(() => _language = selected);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TandemColors.background,
      appBar: AppBar(
        backgroundColor: TandemColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.chevron_left, color: TandemColors.ink, size: 27),
        ),
        title: const Text(
          'Profile and settings',
          style: TextStyle(color: TandemColors.ink, fontSize: 16, fontWeight: FontWeight.w800),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 7, 16, 24),
        children: [
          Row(
            children: [
              const MemberAvatar(name: 'Sara', size: 48),
              const SizedBox(width: 13),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Sara Benali', style: TextStyle(color: TandemColors.ink, fontSize: 15, fontWeight: FontWeight.w800)),
                  SizedBox(height: 3),
                  Text('sara@example.com', style: TextStyle(color: TandemColors.muted, fontSize: 11)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 22),
          const Text('Notifications', style: TextStyle(color: TandemColors.muted, fontSize: 11, fontWeight: FontWeight.w700)),
          const SizedBox(height: 7),
          _SettingToggle(
            label: 'Assigned to me',
            value: _assignedToMe,
            onChanged: (value) => setState(() => _assignedToMe = value),
          ),
          _SettingToggle(
            label: 'Reminders before deadlines',
            value: _deadlineReminders,
            onChanged: (value) => setState(() => _deadlineReminders = value),
          ),
          _SettingToggle(
            label: 'Overdue alerts',
            value: _overdueAlerts,
            onChanged: (value) => setState(() => _overdueAlerts = value),
          ),
          _SettingNavigationRow(
            label: 'Default reminder',
            value: _defaultReminder,
            onTap: _chooseReminder,
          ),
          _SettingNavigationRow(
            label: 'Language',
            value: _language,
            onTap: _chooseLanguage,
          ),
          const SizedBox(height: 155),
          OutlinedButton(
            onPressed: () => _showLocalAction(
              'Sign out',
              'Authentication is not connected in this local UI preview.',
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: TandemColors.ink,
              backgroundColor: TandemColors.surface,
              side: const BorderSide(color: TandemColors.border),
              minimumSize: const Size.fromHeight(45),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
            ),
            child: const Text('Sign out', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  backgroundColor: TandemColors.surface,
                  title: const Text('Delete account?'),
                  content: const Text('Account deletion is not connected in this preview.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                    TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Continue')),
                  ],
                ),
              );
              if (confirmed == true && mounted) {
                await _showLocalAction('Preview only', 'No account was deleted.');
              }
            },
            child: const Text(
              'Delete account',
              style: TextStyle(color: TandemColors.muted, decoration: TextDecoration.underline, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingToggle extends StatelessWidget {
  const _SettingToggle({required this.label, required this.value, required this.onChanged});
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 2),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: TandemColors.border))),
        child: Row(
          children: [
            Expanded(child: Text(label, style: const TextStyle(color: TandemColors.ink, fontSize: 12))),
            Switch(
              value: value,
              onChanged: onChanged,
              activeColor: TandemColors.green,
              activeTrackColor: TandemColors.greenLight,
            ),
          ],
        ),
      );
}

class _SettingNavigationRow extends StatelessWidget {
  const _SettingNavigationRow({required this.label, required this.value, required this.onTap});
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: TandemColors.border))),
          child: Row(
            children: [
              Expanded(child: Text(label, style: const TextStyle(color: TandemColors.ink, fontSize: 12))),
              Text(value, style: const TextStyle(color: TandemColors.muted, fontSize: 11)),
              const SizedBox(width: 7),
              const Icon(Icons.chevron_right, color: TandemColors.muted, size: 18),
            ],
          ),
        ),
      );
}


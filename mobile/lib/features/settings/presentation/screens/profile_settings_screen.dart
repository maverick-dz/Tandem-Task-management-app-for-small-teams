import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/enums/reminder_offset.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/storage/app_language.dart';
import 'package:tandem/core/storage/storage_providers.dart';
import 'package:tandem/core/theme/app_colors.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';
import 'package:tandem/core/utils/task_labels.dart';
import 'package:tandem/core/widgets/app_bottom_sheet.dart';
import 'package:tandem/core/widgets/app_button.dart';
import 'package:tandem/core/widgets/app_dialog.dart';
import 'package:tandem/core/widgets/app_scaffold.dart';
import 'package:tandem/core/widgets/app_text.dart';
import 'package:tandem/core/widgets/avatar_initial.dart';
import 'package:tandem/features/settings/presentation/widgets/sign_out_dialog.dart';

/// Screen 015 (Profile and settings).
class ProfileSettingsScreen extends ConsumerWidget {
  const ProfileSettingsScreen({super.key});

  Future<void> _chooseDefaultReminder(
    BuildContext context,
    WidgetRef ref,
    ReminderOffset current,
  ) async {
    final l10n = context.l10n;
    final type = context.type;
    final chosen = await showAppSheet<ReminderOffset>(
      context: context,
      builder: (sheetContext) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              l10n.settings_defaultReminder,
              style: type.heading(type.lg),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final offset in ReminderOffset.values)
            ListTile(
              contentPadding: EdgeInsets.zero,
              minTileHeight: AppSpacing.minTap,
              title: Text(
                reminderOffsetLabel(l10n, offset),
                style: type.body(),
              ),
              trailing: offset == current
                  ? const Icon(Icons.check_rounded, color: AppColors.accentDeep)
                  : null,
              onTap: () => Navigator.of(sheetContext).pop(offset),
            ),
        ],
      ),
    );
    if (chosen != null) {
      await ref.read(settingsProvider.notifier).setDefaultReminder(chosen);
    }
  }

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    final l10n = context.l10n;
    final confirmed = await showConfirmSheet(
      context: context,
      title: l10n.settings_deleteAccountTitle,
      body: l10n.settings_deleteAccountBody,
      safeLabel: l10n.settings_deleteAccountKeep,
      confirmLabel: l10n.settings_deleteAccountConfirm,
    );
    if (confirmed == true && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.settings_deleteAccountDone)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final type = context.type;
    final user = ref.watch(signedInUserProvider);
    final settings = ref.watch(settingsProvider);
    final effectiveCode =
        settings.forcedLanguageCode ??
        Localizations.localeOf(context).languageCode;
    final currentLanguage =
        (AppLanguage.fromCode(effectiveCode) ?? AppLanguage.english).nativeName;

    return AppScaffold(
      title: l10n.settings_profileSettingsTitle,
      onBack: context.canPop()
          ? context.pop
          : () => context.go(RouteNames.home),
      body: Align(
        alignment: AlignmentDirectional.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(
                child: ListView(
                  children: <Widget>[
                    InkWell(
                      onTap: () => context.push(RouteNames.editProfile),
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: AppSpacing.minTap,
                        ),
                        child: Padding(
                          padding: const EdgeInsetsDirectional.symmetric(
                            vertical: AppSpacing.xs,
                          ),
                          child: Row(
                            children: <Widget>[
                              AvatarInitial(
                                initial: user?.initial ?? '?',
                                tint: avatarTintForId(user?.id ?? ''),
                                size: 48,
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    AppText(
                                      user?.fullName ?? '',
                                      style: type.heading(type.md),
                                    ),
                                    const SizedBox(height: AppSpacing.xxs),
                                    AppText(
                                      user?.email ?? '',
                                      style: type.caption(),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.muted,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Semantics(
                      header: true,
                      child: Text(
                        l10n.settings_notificationsSection,
                        style: type.caption(),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    _SettingSwitchRow(
                      label: l10n.settings_assignedToMe,
                      value: settings.notifyAssignedToMe,
                      onChanged: (value) => ref
                          .read(settingsProvider.notifier)
                          .setNotifyAssignedToMe(value: value),
                    ),
                    _SettingSwitchRow(
                      label: l10n.settings_remindersBeforeDeadlines,
                      value: settings.notifyBeforeDeadline,
                      onChanged: (value) => ref
                          .read(settingsProvider.notifier)
                          .setNotifyBeforeDeadline(value: value),
                    ),
                    _SettingSwitchRow(
                      label: l10n.settings_overdueAlerts,
                      value: settings.notifyOverdue,
                      onChanged: (value) => ref
                          .read(settingsProvider.notifier)
                          .setNotifyOverdue(value: value),
                    ),
                    _SettingLinkRow(
                      label: l10n.settings_defaultReminder,
                      value: reminderOffsetLabel(
                        l10n,
                        settings.defaultReminder,
                      ),
                      onTap: () => _chooseDefaultReminder(
                        context,
                        ref,
                        settings.defaultReminder,
                      ),
                    ),
                    _SettingLinkRow(
                      label: l10n.settings_languageLabel,
                      value: currentLanguage,
                      onTap: () => context.push(RouteNames.language),
                    ),
                    _SettingLinkRow(
                      label: l10n.settings_feedbackTitle,
                      value: '',
                      onTap: () => context.push(RouteNames.feedback),
                    ),
                    _SettingLinkRow(
                      label: l10n.settings_privacyPolicyTitle,
                      value: '',
                      onTap: () => context.push(RouteNames.privacyPolicy),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: l10n.settings_signOut,
                variant: AppButtonVariant.secondary,
                onPressed: () => confirmAndSignOut(context, ref),
              ),
              Center(
                child: AppLinkButton(
                  label: l10n.settings_deleteAccount,
                  onPressed: () => _confirmDeleteAccount(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingSwitchRow extends StatelessWidget {
  const _SettingSwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.rule)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.minTap),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(vertical: 4),
          child: Row(
            children: <Widget>[
              Expanded(child: Text(label, style: context.type.body())),
              Switch(value: value, onChanged: onChanged),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingLinkRow extends StatelessWidget {
  const _SettingLinkRow({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.rule)),
      ),
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.minTap),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: <Widget>[
                Expanded(child: Text(label, style: type.body())),
                if (value.isNotEmpty) ...<Widget>[
                  AppText(value, style: type.caption()),
                  const SizedBox(width: AppSpacing.xs),
                ],
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: AppColors.muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tandem/core/context/app_context.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/enums/reminder_offset.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/network/error_messages.dart';
import 'package:tandem/core/network/session.dart';
import 'package:tandem/core/router/navigation.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/storage/app_language.dart';
import 'package:tandem/core/storage/settings_cubit.dart';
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
import 'package:tandem/features/auth/data/auth_repository.dart';
import 'package:tandem/features/settings/presentation/widgets/sign_out_dialog.dart';

/// Screen 015 (Profile and settings).
class ProfileSettingsScreen extends StatelessWidget {
  const ProfileSettingsScreen({super.key});

  Future<void> _chooseDefaultReminder(
    BuildContext context,
    ReminderOffset current,
  ) async {
    final l10n = context.l10n;
    final type = context.type;
    final settingsCubit = context.read<SettingsCubit>();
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
      await settingsCubit.setDefaultReminder(chosen);
    }
  }

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final sessionCubit = context.read<SessionCubit>();
    final authCubit = context.read<AuthCubit>();
    final repository = context.read<AuthRepository>();
    final confirmed = await showConfirmSheet(
      context: context,
      title: l10n.settings_deleteAccountTitle,
      body: l10n.settings_deleteAccountBody,
      safeLabel: l10n.settings_deleteAccountKeep,
      confirmLabel: l10n.settings_deleteAccountConfirm,
    );
    if (confirmed != true) return;
    try {
      await repository.deleteAccount();
    } on ApiError catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(apiErrorMessage(l10n, error))),
      );
      return;
    }
    await sessionCubit.signOut();
    authCubit.signOut();
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.settings_deleteAccountDone)),
    );
    if (context.mounted) await context.goTo<void>(RouteNames.signIn);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final type = context.type;
    final user = context.watchSignedInUser();
    final settingsCubit = context.watch<SettingsCubit>();
    final settings = settingsCubit.state;
    final effectiveCode =
        settings.forcedLanguageCode ??
        Localizations.localeOf(context).languageCode;
    final currentLanguage =
        (AppLanguage.fromCode(effectiveCode) ?? AppLanguage.english).nativeName;

    return AppScaffold(
      title: l10n.settings_profileSettingsTitle,
      onBack: context.canGoBack()
          ? context.goBack
          : () => context.goTo<void>(RouteNames.home),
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
                      onTap: () => context.pushTo<void>(RouteNames.editProfile),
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
                      onChanged: (value) =>
                          settingsCubit.setNotifyAssignedToMe(value: value),
                    ),
                    _SettingSwitchRow(
                      label: l10n.settings_remindersBeforeDeadlines,
                      value: settings.notifyBeforeDeadline,
                      onChanged: (value) =>
                          settingsCubit.setNotifyBeforeDeadline(value: value),
                    ),
                    _SettingSwitchRow(
                      label: l10n.settings_overdueAlerts,
                      value: settings.notifyOverdue,
                      onChanged: (value) =>
                          settingsCubit.setNotifyOverdue(value: value),
                    ),
                    _SettingLinkRow(
                      label: l10n.settings_defaultReminder,
                      value: reminderOffsetLabel(
                        l10n,
                        settings.defaultReminder,
                      ),
                      onTap: () => _chooseDefaultReminder(
                        context,
                        settings.defaultReminder,
                      ),
                    ),
                    _SettingLinkRow(
                      label: l10n.settings_languageLabel,
                      value: currentLanguage,
                      onTap: () => context.pushTo<void>(RouteNames.language),
                    ),
                    _SettingLinkRow(
                      label: l10n.settings_feedbackTitle,
                      value: '',
                      onTap: () => context.pushTo<void>(RouteNames.feedback),
                    ),
                    _SettingLinkRow(
                      label: l10n.settings_privacyPolicyTitle,
                      value: '',
                      onTap: () =>
                          context.pushTo<void>(RouteNames.privacyPolicy),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: l10n.settings_signOut,
                variant: AppButtonVariant.secondary,
                onPressed: () => confirmAndSignOut(context),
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

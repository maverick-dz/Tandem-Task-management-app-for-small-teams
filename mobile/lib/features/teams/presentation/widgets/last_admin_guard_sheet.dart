import 'package:flutter/material.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';
import 'package:tandem/core/widgets/app_bottom_sheet.dart';
import 'package:tandem/core/widgets/app_button.dart';

/// Screen 047 (Arabic: 106), used when the only Admin of a team would lose
/// the role. The row of the only Admin opens it directly, and it also opens
/// when the repository answers `LAST_ADMIN`.
///
/// "Leave team" is not in v1, so the design's "Stay in the team" becomes a
/// plain "Got it". Returns true when the person chose to make someone else an
/// Admin, false or null otherwise.
Future<bool?> showLastAdminGuardSheet(BuildContext context) {
  return showAppSheet<bool>(
    context: context,
    builder: (sheetContext) {
      final l10n = sheetContext.l10n;
      final type = sheetContext.type;
      return SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Semantics(
              header: true,
              child: Text(
                l10n.teams_lastAdminTitle,
                style: type.heading(type.lg),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(l10n.teams_lastAdminBody, style: type.caption()),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              key: const ValueKey<String>('last-admin-choose'),
              label: l10n.teams_lastAdminAction,
              onPressed: () => Navigator.of(sheetContext).pop(true),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              key: const ValueKey<String>('last-admin-dismiss'),
              label: l10n.teams_lastAdminDismiss,
              variant: AppButtonVariant.secondary,
              onPressed: () => Navigator.of(sheetContext).pop(false),
            ),
          ],
        ),
      );
    },
  );
}

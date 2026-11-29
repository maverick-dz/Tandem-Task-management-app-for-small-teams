import 'package:flutter/material.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/widgets/app_button.dart';
import 'package:tandem/core/widgets/info_banner.dart';

/// "Could not load" with a way to try again: text and an icon, grey, never
/// red.
///
/// Feature-private on purpose: M has no shared error/retry state yet (contract
/// request M-2). When it lands, this file is replaced.
class TeamsLoadError extends StatelessWidget {
  const TeamsLoadError({
    required this.onRetry,
    super.key,
    this.message,
    this.secondary,
  });

  /// The text to show. Defaults to the shared "Could not load the data."
  final String? message;
  final VoidCallback onRetry;

  /// An optional second way out, such as a link to another screen.
  final Widget? secondary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        InfoBanner(
          key: const ValueKey<String>('teams-load-error'),
          text: message ?? l10n.common_loadFailed,
          icon: Icons.info_outline,
        ),
        const SizedBox(height: AppSpacing.md),
        AppButton(
          key: const ValueKey<String>('teams-load-retry'),
          label: l10n.common_retry,
          variant: AppButtonVariant.secondary,
          onPressed: onRetry,
        ),
        if (secondary != null) ...<Widget>[
          const SizedBox(height: AppSpacing.xs),
          Center(child: secondary),
        ],
      ],
    );
  }
}

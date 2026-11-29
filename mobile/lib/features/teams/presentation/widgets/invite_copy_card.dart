import 'package:flutter/material.dart';
import 'package:tandem/core/theme/app_colors.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';
import 'package:tandem/core/widgets/app_text.dart';

/// A card with a small label, a value in the monospace face and a copy button
/// (screen 019). The value is always Latin text, so it is laid out left to
/// right also on Arabic screens.
class InviteCopyCard extends StatelessWidget {
  const InviteCopyCard({
    required this.label,
    required this.value,
    required this.copyLabel,
    required this.onCopy,
    super.key,
    this.copyKey,
  });

  final String label;
  final String value;

  /// Spoken name of the copy button, such as "Copy link".
  final String copyLabel;
  final VoidCallback onCopy;
  final Key? copyKey;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.light,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.rule),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: AppSpacing.md,
          end: AppSpacing.xs,
          top: AppSpacing.sm,
          bottom: AppSpacing.sm,
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(label, style: type.caption()),
                  const SizedBox(height: AppSpacing.xxs),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: AppText(value, style: type.mono(size: type.md)),
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              key: copyKey,
              tooltip: copyLabel,
              constraints: const BoxConstraints(
                minWidth: AppSpacing.minTap,
                minHeight: AppSpacing.minTap,
              ),
              onPressed: onCopy,
              icon: const Icon(Icons.copy_rounded, size: 20),
            ),
          ],
        ),
      ),
    );
  }
}

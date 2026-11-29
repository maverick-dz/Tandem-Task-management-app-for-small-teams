import 'package:flutter/material.dart';
import 'package:tandem/core/theme/app_colors.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';
import 'package:tandem/core/widgets/app_button.dart';

/// The consent tick box of the sign-up screen (screen 003): a 44 point row with
/// its sentence, a "Privacy" link below it and an optional message.
///
/// The state is never colour only: the box shows a tick, the row announces
/// itself as checked, and the message is text.
class ConsentCheckbox extends StatelessWidget {
  const ConsentCheckbox({
    required this.label,
    required this.value,
    required this.onChanged,
    required this.linkLabel,
    required this.onLinkPressed,
    super.key,
    this.errorText,
    this.enabled = true,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final String linkLabel;
  final VoidCallback onLinkPressed;
  final String? errorText;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Semantics(
          checked: value,
          enabled: enabled,
          label: label,
          excludeSemantics: true,
          child: InkWell(
            onTap: enabled ? () => onChanged(!value) : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSpacing.minTap),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: value ? AppColors.accentSoft : AppColors.light,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: value ? AppColors.accent : AppColors.muted,
                        width: 1.5,
                      ),
                    ),
                    child: value
                        ? const Icon(
                            Icons.check_rounded,
                            size: 16,
                            color: AppColors.accentDeep,
                          )
                        : null,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: Text(label, style: type.caption())),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 28 + AppSpacing.sm),
          child: AppLinkButton(
            label: linkLabel,
            onPressed: enabled ? onLinkPressed : null,
          ),
        ),
        if (errorText != null)
          Semantics(
            liveRegion: true,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(top: AppSpacing.xxs),
              child: Text(
                errorText!,
                style: type.caption(color: AppColors.ink2),
              ),
            ),
          ),
      ],
    );
  }
}

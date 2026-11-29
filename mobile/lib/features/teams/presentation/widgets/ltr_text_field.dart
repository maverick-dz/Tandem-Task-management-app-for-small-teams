import 'package:flutter/material.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';

/// A labelled field whose text is always typed left to right, also on Arabic
/// screens: invite codes and links are Latin text.
///
/// Feature-private on purpose: M's `AppTextField` has no text direction,
/// `focusNode`, `onSubmitted` or capitalisation (contract request M-1). When
/// M extends it, this file is deleted and the screens switch over.
class LtrTextField extends StatelessWidget {
  const LtrTextField({
    required this.label,
    required this.controller,
    super.key,
    this.hint,
    this.errorText,
    this.enabled = true,
    this.focusNode,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.onChanged,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? errorText;
  final bool enabled;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label, style: type.label()),
        const SizedBox(height: AppSpacing.xxs),
        TextField(
          controller: controller,
          focusNode: focusNode,
          enabled: enabled,
          autocorrect: false,
          enableSuggestions: false,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          textCapitalization: textCapitalization,
          textDirection: TextDirection.ltr,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          style: type.body(),
          decoration: InputDecoration(
            hintText: hint,
            errorText: errorText,
            counterText: '',
          ),
        ),
      ],
    );
  }
}

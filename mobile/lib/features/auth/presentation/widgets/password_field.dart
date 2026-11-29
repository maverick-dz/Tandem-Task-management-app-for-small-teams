import 'package:flutter/material.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/theme/app_colors.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';

/// A labelled password field with a show/hide toggle.
///
/// Feature-private on purpose: `AppTextField` has no `obscureText`, autofill or
/// submit support yet (contract U-05, request M-1). When M extends it, this
/// file is deleted and the screens switch over.
///
/// Passwords are always typed left to right, also on Arabic screens. They are
/// never trimmed or changed.
class PasswordField extends StatefulWidget {
  const PasswordField({
    required this.label,
    required this.controller,
    super.key,
    this.hint,
    this.errorText,
    this.enabled = true,
    this.focusNode,
    this.autofillHints,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? errorText;
  final bool enabled;
  final FocusNode? focusNode;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final type = context.type;
    final toggleLabel = _hidden
        ? l10n.auth_showPassword
        : l10n.auth_hidePassword;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(widget.label, style: type.label()),
        const SizedBox(height: AppSpacing.xxs),
        TextField(
          controller: widget.controller,
          focusNode: widget.focusNode,
          enabled: widget.enabled,
          obscureText: _hidden,
          autocorrect: false,
          enableSuggestions: false,
          autofillHints: widget.autofillHints,
          keyboardType: TextInputType.visiblePassword,
          textInputAction: widget.textInputAction,
          textDirection: TextDirection.ltr,
          onChanged: widget.onChanged,
          onSubmitted: widget.onSubmitted,
          style: type.body(),
          decoration: InputDecoration(
            hintText: widget.hint,
            errorText: widget.errorText,
            counterText: '',
            suffixIcon: Semantics(
              button: true,
              label: toggleLabel,
              excludeSemantics: true,
              child: IconButton(
                constraints: const BoxConstraints(
                  minWidth: AppSpacing.minTap,
                  minHeight: AppSpacing.minTap,
                ),
                onPressed: widget.enabled
                    ? () => setState(() => _hidden = !_hidden)
                    : null,
                icon: Icon(
                  _hidden
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 20,
                  color: AppColors.ink,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

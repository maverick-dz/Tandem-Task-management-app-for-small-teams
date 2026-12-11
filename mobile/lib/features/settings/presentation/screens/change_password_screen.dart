import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tandem/core/domain/validation/field_validators.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/network/error_messages.dart';
import 'package:tandem/core/router/navigation.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/widgets/app_button.dart';
import 'package:tandem/core/widgets/app_scaffold.dart';
import 'package:tandem/core/widgets/info_banner.dart';
import 'package:tandem/features/auth/data/auth_repository.dart';
import 'package:tandem/features/auth/presentation/widgets/auth_messages.dart';
import 'package:tandem/features/auth/presentation/widgets/password_field.dart';

/// Change the password while signed in: current, new, confirm.
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final TextEditingController _current = TextEditingController();
  final TextEditingController _new = TextEditingController();
  final TextEditingController _confirm = TextEditingController();
  final FocusNode _newFocus = FocusNode();
  final FocusNode _confirmFocus = FocusNode();

  bool _saving = false;
  bool _wrongCurrent = false;
  bool _sameAsCurrent = false;
  FieldIssue? _currentIssue;
  FieldIssue? _newIssue;
  FieldIssue? _confirmIssue;
  ApiError? _error;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    _newFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    final currentIssue = _current.text.isEmpty ? FieldIssue.required : null;
    final newIssue = validatePassword(_new.text);
    final confirmIssue = newIssue == null
        ? validatePasswordConfirmation(_new.text, _confirm.text)
        : null;
    final same = newIssue == null && _new.text == _current.text;
    setState(() {
      _currentIssue = currentIssue;
      _newIssue = newIssue;
      _confirmIssue = confirmIssue;
      _sameAsCurrent = same;
      _wrongCurrent = false;
      _error = null;
    });
    if (currentIssue != null ||
        newIssue != null ||
        confirmIssue != null ||
        same) {
      return;
    }

    final repository = context.read<AuthRepository>();
    final messenger = ScaffoldMessenger.of(context);
    final doneText = context.l10n.settings_changePasswordDone;
    setState(() => _saving = true);
    try {
      await repository.changePassword(
        currentPassword: _current.text,
        newPassword: _new.text,
      );
    } on ApiError catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        if (error.kind == ApiErrorKind.invalidCredentials) {
          _wrongCurrent = true;
        } else {
          _error = error;
        }
      });
      return;
    }
    if (!mounted) return;
    messenger.showSnackBar(SnackBar(content: Text(doneText)));
    context.goBack<void>();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppScaffold(
      title: l10n.settings_changePassword,
      onBack: context.goBack,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: ListView(
              children: <Widget>[
                PasswordField(
                  label: l10n.settings_currentPasswordLabel,
                  controller: _current,
                  enabled: !_saving,
                  autofillHints: const <String>[AutofillHints.password],
                  textInputAction: TextInputAction.next,
                  errorText: _wrongCurrent
                      ? l10n.settings_currentPasswordWrong
                      : _currentIssue == null
                      ? null
                      : passwordIssueText(l10n, _currentIssue!),
                  onSubmitted: (_) => _newFocus.requestFocus(),
                ),
                const SizedBox(height: AppSpacing.md),
                PasswordField(
                  label: l10n.auth_newPasswordLabel,
                  hint: l10n.auth_passwordHintSignUp,
                  controller: _new,
                  focusNode: _newFocus,
                  enabled: !_saving,
                  autofillHints: const <String>[AutofillHints.newPassword],
                  textInputAction: TextInputAction.next,
                  errorText: _sameAsCurrent
                      ? l10n.settings_newPasswordSame
                      : _newIssue == null
                      ? null
                      : passwordIssueText(l10n, _newIssue!),
                  onSubmitted: (_) => _confirmFocus.requestFocus(),
                ),
                const SizedBox(height: AppSpacing.md),
                PasswordField(
                  label: l10n.auth_confirmPasswordLabel,
                  hint: l10n.auth_confirmPasswordHint,
                  controller: _confirm,
                  focusNode: _confirmFocus,
                  enabled: !_saving,
                  autofillHints: const <String>[AutofillHints.newPassword],
                  textInputAction: TextInputAction.done,
                  errorText: _confirmIssue == null
                      ? null
                      : confirmIssueText(l10n, _confirmIssue!),
                  onSubmitted: (_) => _submit(),
                ),
                if (_error != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.md),
                  InfoBanner(text: apiErrorMessage(l10n, _error!)),
                ],
              ],
            ),
          ),
          AppButton(
            label: l10n.settings_saveChanges,
            onPressed: _saving ? null : _submit,
            isLoading: _saving,
          ),
        ],
      ),
    );
  }
}

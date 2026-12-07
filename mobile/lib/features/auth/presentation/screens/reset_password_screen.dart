import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/network/error_messages.dart';
import 'package:tandem/core/router/navigation.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/widgets/app_button.dart';
import 'package:tandem/core/widgets/app_text_field.dart';
import 'package:tandem/features/auth/presentation/state/password_reset_controller.dart';
import 'package:tandem/features/auth/presentation/widgets/auth_error_banner.dart';
import 'package:tandem/features/auth/presentation/widgets/auth_messages.dart';
import 'package:tandem/features/auth/presentation/widgets/auth_page.dart';

/// Screen 016: reset password. One email field and one action.
///
/// Nothing is sent in the prototype (contract D.4). The outcome looks the same
/// whether or not the address belongs to an account, so the screen never
/// reveals which addresses exist.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  late final TextEditingController _email;

  @override
  void initState() {
    super.initState();
    // Coming back to this screen shows the address that was typed before.
    _email = TextEditingController(
      text: context.read<PasswordResetCubit>().state.email,
    );
    // Old messages (a network banner, a field problem) do not follow the
    // person here.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<PasswordResetCubit>().clearMessages();
      }
    });
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _back() {
    if (context.canGoBack()) {
      context.goBack<void>();
    } else {
      context.goTo<void>(RouteNames.signIn);
    }
  }

  Future<void> _submit() async {
    final ok = await context.read<PasswordResetCubit>().request(_email.text);
    if (ok && mounted) {
      // Replace this screen so back from "Check your email" lands on sign-in,
      // not on a form whose request is already sent.
      await context.replaceWith<void, void>(RouteNames.checkEmail);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.watch<PasswordResetCubit>();
    final state = cubit.state;
    final emailIssue = state.emailIssue;

    return AuthPage(
      title: l10n.auth_resetTitle,
      subtitle: l10n.auth_resetBody,
      onBack: _back,
      actions: <Widget>[
        AppButton(
          label: l10n.auth_resetAction,
          onPressed: state.submitting ? null : _submit,
          isLoading: state.submitting,
        ),
      ],
      children: <Widget>[
        AppTextField(
          label: l10n.auth_emailLabel,
          hint: l10n.auth_emailHint,
          controller: _email,
          enabled: !state.submitting,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          errorText: emailIssue == null
              ? null
              : emailIssueText(l10n, emailIssue),
          onChanged: (_) => cubit.clearMessages(),
        ),
        if (state.error != null) ...<Widget>[
          const SizedBox(height: AppSpacing.md),
          AuthErrorBanner(text: apiErrorMessage(l10n, state.error!)),
        ],
      ],
    );
  }
}

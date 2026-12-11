import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/network/error_messages.dart';
import 'package:tandem/core/router/navigation.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/storage/settings_cubit.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/widgets/app_button.dart';
import 'package:tandem/core/widgets/app_text_field.dart';
import 'package:tandem/core/widgets/info_banner.dart';
import 'package:tandem/features/auth/data/auth_repository.dart';
import 'package:tandem/features/auth/presentation/state/password_changed_notice.dart';
import 'package:tandem/features/auth/presentation/state/sign_in_controller.dart';
import 'package:tandem/features/auth/presentation/widgets/auth_error_banner.dart';
import 'package:tandem/features/auth/presentation/widgets/auth_messages.dart';
import 'package:tandem/features/auth/presentation/widgets/auth_page.dart';
import 'package:tandem/features/auth/presentation/widgets/password_field.dart';
import 'package:tandem/core/network/session.dart';

/// Screens 004 and 043: sign in. A wrong email or password shows a calm banner,
/// keeps the email and clears the password.
///
/// There is no navigation after success here: signing in changes the auth
/// state and the router's guard moves the person on (reminders prompt, then
/// home), so nothing can race it.
class SignInScreen extends StatelessWidget {
  const SignInScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SignInCubit>(
      create: (context) => SignInCubit(
        repository: context.read<AuthRepository>(),
        authCubit: context.read<AuthCubit>(),
        settingsCubit: context.read<SettingsCubit>(),
        sessionCubit: context.read<SessionCubit>(),
      ),

      child: const _SignInView(),
    );
  }
}

class _SignInView extends StatefulWidget {
  const _SignInView();

  @override
  State<_SignInView> createState() => _SignInViewState();
}

class _SignInViewState extends State<_SignInView> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final FocusNode _passwordFocus = FocusNode();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final cubit = context.read<SignInCubit>();
    final ok = await cubit.submit(email: _email.text, password: _password.text);
    if (ok || !mounted) return;
    // Wrong credentials: keep the email, clear the password, and put the
    // cursor where the person will type next.
    if (cubit.state.invalidCredentials) {
      _password.clear();
      _passwordFocus.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.watch<SignInCubit>();
    final state = cubit.state;
    final notice = context.watch<PasswordChangedNoticeCubit>().state;
    final clearNotice = context.read<PasswordChangedNoticeCubit>().clear;
    final emailIssue = state.emailIssue;
    final passwordIssue = state.passwordIssue;

    return AuthPage(
      title: l10n.auth_signInTitle,
      subtitle: l10n.auth_signInSubtitle,
      onBack: context.canGoBack() ? context.goBack : null,
      actions: <Widget>[
        AppButton(
          label: l10n.auth_signInAction,
          onPressed: state.submitting ? null : _submit,
          isLoading: state.submitting,
        ),
        Center(
          child: AppLinkButton(
            label: l10n.auth_signInNoAccount,
            onPressed: state.submitting
                ? null
                : () => context.goTo<void>(RouteNames.signUp),
          ),
        ),
      ],
      children: <Widget>[
        if (notice) ...<Widget>[
          InfoBanner(
            text: l10n.auth_newPasswordDone,
            icon: Icons.check_circle_outline,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        // Keys keep each field's state when the note above them appears or
        // goes away. Without them the fields shift position, Flutter rebuilds
        // them, and the email field loses focus after the first keystroke.
        AppTextField(
          key: const ValueKey<String>('sign-in-email'),
          label: l10n.auth_emailLabel,
          hint: l10n.auth_emailHint,
          controller: _email,
          enabled: !state.submitting,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          errorText: emailIssue == null
              ? null
              : emailIssueText(l10n, emailIssue),
          onChanged: (_) {
            cubit.clearMessages();
            clearNotice();
          },
        ),
        const SizedBox(height: AppSpacing.md),
        PasswordField(
          key: const ValueKey<String>('sign-in-password'),
          label: l10n.auth_passwordLabel,
          hint: l10n.auth_passwordHintSignIn,
          controller: _password,
          focusNode: _passwordFocus,
          enabled: !state.submitting,
          autofillHints: const <String>[AutofillHints.password],
          textInputAction: TextInputAction.done,
          errorText: passwordIssue == null
              ? null
              : passwordIssueText(l10n, passwordIssue),
          onChanged: (_) {
            cubit.clearMessages();
            clearNotice();
          },
          onSubmitted: (_) => _submit(),
        ),
        if (state.error != null) ...<Widget>[
          const SizedBox(height: AppSpacing.md),
          AuthErrorBanner(text: apiErrorMessage(l10n, state.error!)),
        ],
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: AppLinkButton(
            label: l10n.auth_signInForgot,
            onPressed: state.submitting
                ? null
                : () => context.pushTo<void>(RouteNames.resetPassword),
          ),
        ),
      ],
    );
  }
}

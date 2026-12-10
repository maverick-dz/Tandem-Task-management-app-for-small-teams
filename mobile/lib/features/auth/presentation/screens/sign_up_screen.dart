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
import 'package:tandem/features/auth/data/auth_repository.dart';
import 'package:tandem/features/auth/presentation/state/sign_up_controller.dart';
import 'package:tandem/features/auth/presentation/widgets/auth_error_banner.dart';
import 'package:tandem/features/auth/presentation/widgets/auth_messages.dart';
import 'package:tandem/features/auth/presentation/widgets/auth_page.dart';
import 'package:tandem/features/auth/presentation/widgets/consent_checkbox.dart';
import 'package:tandem/features/auth/presentation/widgets/password_field.dart';
import 'package:tandem/core/network/session.dart';

/// Screen 003: create an account. The email-taken error sits on the email
/// field; every other failure is a banner.
///
/// The consent box starts ticked when the person already agreed on the privacy
/// screen, so they are not asked twice. Like sign-in, success is followed by
/// the router's guard, not by this screen.
class SignUpScreen extends StatelessWidget {
  const SignUpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SignUpCubit>(
      create: (context) => SignUpCubit(
        // SignUpCubit in the other file
        repository: context.read<AuthRepository>(),
        authCubit: context.read<AuthCubit>(),
        settingsCubit: context.read<SettingsCubit>(),
        sessionCubit: context.read<SessionCubit>(),
      ),
      child: const _SignUpView(),
    );
  }
}

class _SignUpView extends StatefulWidget {
  const _SignUpView();

  @override
  State<_SignUpView> createState() => _SignUpViewState();
}

class _SignUpViewState extends State<_SignUpView> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  late bool _consent = context.read<SettingsCubit>().state.privacyConsent;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    // Success needs nothing here: the guard moves the person on. An email
    // already in use shows on the email field, and the form keeps its values.
    await context.read<SignUpCubit>().submit(
      fullName: _name.text,
      email: _email.text,
      password: _password.text,
      consent: _consent,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.watch<SignUpCubit>();
    final state = cubit.state;
    final nameIssue = state.nameIssue;
    final emailIssue = state.emailIssue;
    final passwordIssue = state.passwordIssue;

    final String? emailError = state.emailTaken
        ? apiErrorMessage(l10n, state.error!)
        : (emailIssue == null ? null : emailIssueText(l10n, emailIssue));

    return AuthPage(
      title: l10n.auth_signUpTitle,
      subtitle: l10n.auth_signUpSubtitle,
      onBack: context.canGoBack() ? context.goBack : null,
      actions: <Widget>[
        AppButton(
          label: l10n.auth_signUpAction,
          onPressed: state.submitting ? null : _submit,
          isLoading: state.submitting,
        ),
        Center(
          child: AppLinkButton(
            label: l10n.auth_signUpHaveAccount,
            onPressed: state.submitting
                ? null
                : () => context.goTo<void>(RouteNames.signIn),
          ),
        ),
      ],
      children: <Widget>[
        if (state.hasBannerError) ...<Widget>[
          AuthErrorBanner(text: apiErrorMessage(l10n, state.error!)),
          const SizedBox(height: AppSpacing.md),
        ],
        // Keys keep each field's state when the banner above appears or goes.
        AppTextField(
          key: const ValueKey<String>('sign-up-name'),
          label: l10n.auth_fullNameLabel,
          hint: l10n.auth_fullNameHint,
          controller: _name,
          enabled: !state.submitting,
          keyboardType: TextInputType.name,
          textInputAction: TextInputAction.next,
          errorText: nameIssue == null ? null : nameIssueText(l10n, nameIssue),
          onChanged: (_) => cubit.clearMessages(),
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          key: const ValueKey<String>('sign-up-email'),
          label: l10n.auth_emailLabel,
          hint: l10n.auth_emailHint,
          controller: _email,
          enabled: !state.submitting,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          errorText: emailError,
          onChanged: (_) => cubit.clearMessages(),
        ),
        const SizedBox(height: AppSpacing.md),
        PasswordField(
          key: const ValueKey<String>('sign-up-password'),
          label: l10n.auth_passwordLabel,
          hint: l10n.auth_passwordHintSignUp,
          controller: _password,
          enabled: !state.submitting,
          autofillHints: const <String>[AutofillHints.newPassword],
          textInputAction: TextInputAction.done,
          errorText: passwordIssue == null
              ? null
              : passwordIssueText(l10n, passwordIssue),
          onChanged: (_) => cubit.clearMessages(),
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: AppSpacing.lg),
        ConsentCheckbox(
          label: l10n.settings_privacyConsent,
          value: _consent,
          enabled: !state.submitting,
          linkLabel: l10n.auth_signUpPrivacyLink,
          onLinkPressed: () => context.pushTo<void>(RouteNames.privacyPolicy),
          errorText: state.consentMissing
              ? l10n.auth_errorConsentRequired
              : null,
          onChanged: (value) {
            setState(() => _consent = value);
            cubit.clearMessages();
          },
        ),
      ],
    );
  }
}

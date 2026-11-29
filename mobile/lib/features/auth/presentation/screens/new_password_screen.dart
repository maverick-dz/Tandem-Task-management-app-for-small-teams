import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/network/error_messages.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/theme/app_colors.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/widgets/app_button.dart';
import 'package:tandem/core/widgets/loading_skeleton.dart';
import 'package:tandem/features/auth/presentation/state/password_changed_notice.dart';
import 'package:tandem/features/auth/presentation/state/password_reset_controller.dart';
import 'package:tandem/features/auth/presentation/widgets/auth_error_banner.dart';
import 'package:tandem/features/auth/presentation/widgets/auth_messages.dart';
import 'package:tandem/features/auth/presentation/widgets/auth_page.dart';
import 'package:tandem/features/auth/presentation/widgets/password_field.dart';

/// Screen 042: choose a new password, and its "link not valid" state.
///
/// The simulated link is read from the controller's status, never from a
/// token (contract D.4). A link that is missing, expired or already used shows
/// "Link not valid" with a way to ask for a new one. Success goes back to
/// sign-in with a note and does not sign anyone in.
class NewPasswordScreen extends ConsumerStatefulWidget {
  const NewPasswordScreen({super.key});

  @override
  ConsumerState<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends ConsumerState<NewPasswordScreen> {
  final TextEditingController _password = TextEditingController();
  final TextEditingController _confirm = TextEditingController();
  final FocusNode _confirmFocus = FocusNode();

  /// True once the password was saved, so the screen does not flash "Link not
  /// valid" (the used link) in the frame before it leaves.
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    // A provider cannot change while the tree builds.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final controller = ref.read(passwordResetControllerProvider.notifier);
      controller.clearMessages();
      controller.loadStatus();
    });
  }

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(RouteNames.signIn);
    }
  }

  Future<void> _submit() async {
    final controller = ref.read(passwordResetControllerProvider.notifier);
    final ok = await controller.complete(
      password: _password.text,
      confirmation: _confirm.text,
    );
    if (!mounted) return;
    if (!ok) return;
    setState(() => _saved = true);
    ref.read(passwordChangedNoticeProvider.notifier).show();
    // The request is finished: forget it, then leave. Going first would make
    // the guard and the screen race the reset.
    await controller.reset();
    if (!mounted) return;
    context.go(RouteNames.signIn);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(passwordResetControllerProvider);

    if (!_saved && !state.statusKnown) return _loading(context);
    if (!_saved && !state.linkUsable) return _invalid(context);
    return _form(context, state);
  }

  Widget _loading(BuildContext context) {
    final l10n = context.l10n;
    return AuthPage(
      title: l10n.auth_newPasswordTitle,
      onBack: _back,
      actions: const <Widget>[],
      children: <Widget>[LoadingSkeleton(semanticsLabel: l10n.common_loading)],
    );
  }

  Widget _invalid(BuildContext context) {
    final l10n = context.l10n;
    return AuthPage(
      centered: true,
      title: l10n.auth_resetLinkInvalidTitle,
      subtitle: l10n.auth_resetLinkInvalidBody,
      onBack: _back,
      leading: ExcludeSemantics(
        child: Container(
          width: 80,
          height: 80,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.late,
          ),
          child: const Icon(
            Icons.link_off_rounded,
            size: 36,
            color: AppColors.lateInk,
          ),
        ),
      ),
      actions: <Widget>[
        AppButton(
          label: l10n.auth_resetLinkInvalidAction,
          onPressed: () => context.go(RouteNames.resetPassword),
        ),
        Center(
          child: AppLinkButton(
            label: l10n.auth_resetBack,
            onPressed: () => context.go(RouteNames.signIn),
          ),
        ),
      ],
      children: const <Widget>[],
    );
  }

  Widget _form(BuildContext context, PasswordResetState state) {
    final l10n = context.l10n;
    final controller = ref.read(passwordResetControllerProvider.notifier);
    final passwordIssue = state.passwordIssue;
    final confirmIssue = state.confirmIssue;

    return AuthPage(
      title: l10n.auth_newPasswordTitle,
      subtitle: l10n.auth_newPasswordSubtitle,
      onBack: _back,
      actions: <Widget>[
        AppButton(
          label: l10n.auth_newPasswordAction,
          onPressed: state.submitting || _saved ? null : _submit,
          isLoading: state.submitting,
        ),
      ],
      children: <Widget>[
        PasswordField(
          label: l10n.auth_newPasswordLabel,
          hint: l10n.auth_passwordHintSignUp,
          controller: _password,
          enabled: !state.submitting,
          autofillHints: const <String>[AutofillHints.newPassword],
          textInputAction: TextInputAction.next,
          errorText: passwordIssue == null
              ? null
              : passwordIssueText(l10n, passwordIssue),
          onChanged: (_) => controller.clearMessages(),
          onSubmitted: (_) => _confirmFocus.requestFocus(),
        ),
        const SizedBox(height: AppSpacing.md),
        PasswordField(
          label: l10n.auth_confirmPasswordLabel,
          hint: l10n.auth_confirmPasswordHint,
          controller: _confirm,
          focusNode: _confirmFocus,
          enabled: !state.submitting,
          autofillHints: const <String>[AutofillHints.newPassword],
          textInputAction: TextInputAction.done,
          errorText: confirmIssue == null
              ? null
              : confirmIssueText(l10n, confirmIssue),
          onChanged: (_) => controller.clearMessages(),
          onSubmitted: (_) => _submit(),
        ),
        if (state.error != null) ...<Widget>[
          const SizedBox(height: AppSpacing.md),
          AuthErrorBanner(text: apiErrorMessage(l10n, state.error!)),
        ],
      ],
    );
  }
}

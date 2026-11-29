import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/network/error_messages.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/theme/app_colors.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';
import 'package:tandem/core/widgets/app_button.dart';
import 'package:tandem/core/widgets/info_banner.dart';
import 'package:tandem/features/auth/presentation/state/password_reset_controller.dart';
import 'package:tandem/features/auth/presentation/widgets/auth_error_banner.dart';
import 'package:tandem/features/auth/presentation/widgets/auth_page.dart';

/// Screen 017: check your email.
///
/// The wording does not say whether an account exists. Because nothing is sent
/// in the prototype, the screen carries a visible notice and a "Continue with
/// the simulated link" action that stands in for opening the email (contract
/// D.4).
class CheckEmailScreen extends ConsumerStatefulWidget {
  const CheckEmailScreen({super.key});

  @override
  ConsumerState<CheckEmailScreen> createState() => _CheckEmailScreenState();
}

class _CheckEmailScreenState extends ConsumerState<CheckEmailScreen> {
  /// True after "Send the link again" worked, until the next attempt.
  bool _resent = false;

  @override
  void initState() {
    super.initState();
    // There is nothing to check without a request (a restart, a copied
    // address). Start from the form instead of showing an empty page.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ref.read(passwordResetControllerProvider).email.isEmpty) {
        context.go(RouteNames.resetPassword);
      }
    });
  }

  Future<void> _resend() async {
    setState(() => _resent = false);
    final ok = await ref
        .read(passwordResetControllerProvider.notifier)
        .resend();
    if (!mounted) return;
    setState(() => _resent = ok);
  }

  Future<void> _backToSignIn() async {
    await ref.read(passwordResetControllerProvider.notifier).reset();
    if (!mounted) return;
    context.go(RouteNames.signIn);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final type = context.type;
    final state = ref.watch(passwordResetControllerProvider);

    return AuthPage(
      centered: true,
      title: l10n.auth_checkEmailTitle,
      subtitle: l10n.auth_checkEmailBody,
      leading: ExcludeSemantics(
        child: Container(
          width: 80,
          height: 80,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.accentSoft,
          ),
          child: const Icon(
            Icons.mail_outline_rounded,
            size: 36,
            color: AppColors.ink,
          ),
        ),
      ),
      actions: <Widget>[
        AppButton(
          label: l10n.auth_checkEmailBack,
          onPressed: state.submitting ? null : _backToSignIn,
        ),
        Center(
          child: AppLinkButton(
            label: l10n.auth_checkEmailResend,
            onPressed: state.submitting ? null : _resend,
          ),
        ),
      ],
      children: <Widget>[
        // An address is always read left to right, in any language.
        Directionality(
          textDirection: TextDirection.ltr,
          child: Text(
            state.email,
            textAlign: TextAlign.center,
            style: type.bodyMedium(),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        InfoBanner(
          text: l10n.auth_checkEmailPrototypeNotice,
          icon: Icons.info_outline,
        ),
        if (state.error != null) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          AuthErrorBanner(text: apiErrorMessage(l10n, state.error!)),
        ] else if (_resent) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          InfoBanner(
            text: l10n.auth_checkEmailResent,
            icon: Icons.check_circle_outline,
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        AppButton(
          label: l10n.auth_checkEmailOpenLink,
          variant: AppButtonVariant.secondary,
          onPressed: state.submitting
              ? null
              : () => context.push(RouteNames.newPassword),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/network/session.dart';
import 'package:tandem/core/router/navigation.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/storage/settings_cubit.dart';
import 'package:tandem/core/theme/app_colors.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';
import 'package:tandem/core/widgets/progress_bar.dart';
import 'package:tandem/features/auth/presentation/state/password_reset_controller.dart';
import 'package:tandem/features/onboarding/presentation/state/splash_decision.dart';
import 'package:tandem/features/onboarding/presentation/widgets/app_icon_tile.dart';

/// Screen 001. Shows the icon while the stored sign-in is looked up, then goes
/// on to the right first screen.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    this.minimumDuration = const Duration(milliseconds: 1200),
  });

  /// The splash stays at least this long, so that it never flashes.
  final Duration minimumDuration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progress = AnimationController(
    vsync: this,
    duration: widget.minimumDuration,
  );

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final sessionCubit = context.read<SessionCubit>();
    final settingsCubit = context.read<SettingsCubit>();
    final authCubit = context.read<AuthCubit>();
    final restore = sessionCubit.restore();
    await Future.wait<void>(<Future<void>>[restore, _progress.forward()]);
    if (!mounted) return;

    final signedIn = sessionCubit.state.signedIn || authCubit.state.isSignedIn;
    final pendingReset = context.read<PasswordResetCubit>().state.token != null;
    final route = pendingReset && !signedIn
        ? RouteNames.newPassword
        : nextRouteAfterSplash(
            settings: settingsCubit.state,
            signedIn: signedIn,
          );
    context.goTo<void>(route);
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: AppColors.paper,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const AppIconTile(),
                    const SizedBox(height: AppSpacing.md),
                    Text(l10n.appName, style: type.heading(type.xxxl)),
                    const SizedBox(height: AppSpacing.xs),
                    Text(l10n.common_tagline, style: type.caption()),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.xl,
              ),
              child: AnimatedBuilder(
                animation: _progress,
                builder: (context, _) =>
                    AppProgressBar(fraction: _progress.value),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

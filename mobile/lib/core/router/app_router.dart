import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/router/route_guard.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/router/router_refresh.dart';
import 'package:tandem/features/notifications/presentation/screens/allow_reminders_screen.dart';
import 'package:tandem/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:tandem/features/onboarding/presentation/screens/splash_screen.dart';
import 'package:tandem/features/settings/presentation/screens/edit_profile_screen.dart';
import 'package:tandem/features/settings/presentation/screens/feedback_screen.dart';
import 'package:tandem/features/settings/presentation/screens/language_screen.dart';
import 'package:tandem/features/settings/presentation/screens/privacy_consent_screen.dart';
import 'package:tandem/features/settings/presentation/screens/privacy_policy_screen.dart';
import 'package:tandem/features/tasks/presentation/screens/board_screen.dart';
import 'package:tandem/features/teams/presentation/screens/team_gate_screen.dart';

/// Owner: R. Created by M with the routes of M's screens, so the app starts;
/// R adds the guard and the routes of the sign-in, teams and alerts screens.
///
/// The router is built once. The guard reads the auth and team state when it
/// runs, and [routerRefreshProvider] makes it run again when they change.
final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: RouteNames.splash,
    refreshListenable: ref.watch(routerRefreshProvider),
    redirect: (context, state) => redirectFor(
      auth: ref.read(authStateProvider),
      team: ref.read(activeTeamProvider),
      location: state.uri.toString(),
    ),
    routes: <RouteBase>[
      GoRoute(path: RouteNames.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(
        path: RouteNames.onboarding,
        builder: (_, _) => const OnboardingScreen(),
      ),
      GoRoute(
        path: RouteNames.privacy,
        builder: (_, _) => const PrivacyConsentScreen(),
      ),
      GoRoute(
        path: RouteNames.privacyPolicy,
        builder: (_, _) => const PrivacyPolicyScreen(),
      ),
      GoRoute(
        path: RouteNames.allowReminders,
        builder: (_, _) => const AllowRemindersScreen(),
      ),
      GoRoute(
        path: RouteNames.language,
        builder: (_, _) => const LanguageScreen(),
      ),
      GoRoute(
        path: RouteNames.editProfile,
        builder: (_, _) => const EditProfileScreen(),
      ),
      GoRoute(
        path: RouteNames.feedback,
        builder: (_, _) => const FeedbackScreen(),
      ),
      GoRoute(
        path: RouteNames.boardPattern,
        builder: (_, state) =>
            BoardScreen(teamId: state.pathParameters['teamId']!),
      ),
      GoRoute(
        path: RouteNames.teamGate,
        builder: (_, _) => const TeamGateScreen(),
      ),
      // Screens still to come (R: steps 12 to 16, N and M: their own), until
      // they land.
      for (final path in <String>[
        RouteNames.signIn,
        RouteNames.signUp,
        RouteNames.resetPassword,
        RouteNames.checkEmail,
        RouteNames.newPassword,
        RouteNames.home,
        RouteNames.newTask,
        RouteNames.changePassword,
        RouteNames.teamSetup,
        RouteNames.joinTeam,
        RouteNames.teamSwitcher,
        RouteNames.rolesInfo,
        RouteNames.joinedTeamPattern,
        RouteNames.teamMembersPattern,
        RouteNames.invitePattern,
        RouteNames.teamSettingsPattern,
        RouteNames.alerts,
      ])
        GoRoute(
          path: path,
          builder: (_, _) => _Placeholder(path: path),
        ),
    ],
  );
});

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.path});

  final String path;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(child: Text('${context.l10n.appName}: $path')),
    );
  }
}

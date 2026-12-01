import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/router/app_shell.dart';
import 'package:tandem/core/router/route_guard.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/router/router_refresh.dart';
import 'package:tandem/core/storage/storage_providers.dart';
import 'package:tandem/features/auth/presentation/screens/check_email_screen.dart';
import 'package:tandem/features/auth/presentation/screens/new_password_screen.dart';
import 'package:tandem/features/auth/presentation/screens/reset_password_screen.dart';
import 'package:tandem/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:tandem/features/auth/presentation/screens/sign_up_screen.dart';
import 'package:tandem/features/dashboard/presentation/screens/team_dashboard_screen.dart';
import 'package:tandem/features/notifications/presentation/screens/alerts_screen.dart';
import 'package:tandem/features/notifications/presentation/screens/allow_reminders_screen.dart';
import 'package:tandem/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:tandem/features/onboarding/presentation/screens/splash_screen.dart';
import 'package:tandem/features/progress/presentation/screens/progress_screen.dart';
import 'package:tandem/features/settings/presentation/screens/edit_profile_screen.dart';
import 'package:tandem/features/settings/presentation/screens/feedback_screen.dart';
import 'package:tandem/features/settings/presentation/screens/language_screen.dart';
import 'package:tandem/features/settings/presentation/screens/privacy_consent_screen.dart';
import 'package:tandem/features/settings/presentation/screens/privacy_policy_screen.dart';
import 'package:tandem/features/settings/presentation/screens/profile_settings_screen.dart';
import 'package:tandem/features/tasks/presentation/screens/board_screen.dart';
import 'package:tandem/features/tasks/presentation/screens/task_detail_screen.dart';
import 'package:tandem/features/tasks/presentation/screens/task_form_screen.dart';
import 'package:tandem/features/tasks/presentation/screens/tasks_screen.dart';
import 'package:tandem/features/teams/presentation/screens/invite_members_screen.dart';
import 'package:tandem/features/teams/presentation/screens/join_team_screen.dart';
import 'package:tandem/features/teams/presentation/screens/joined_team_screen.dart';
import 'package:tandem/features/teams/presentation/screens/roles_info_screen.dart';
import 'package:tandem/features/teams/presentation/screens/team_and_roles_screen.dart';
import 'package:tandem/features/teams/presentation/screens/team_gate_screen.dart';
import 'package:tandem/features/teams/presentation/screens/team_settings_screen.dart';
import 'package:tandem/features/teams/presentation/screens/team_setup_screen.dart';
import 'package:tandem/features/teams/presentation/screens/team_switcher_screen.dart';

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
      reminderPromptSeen: ref.read(settingsProvider).reminderPromptSeen,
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
      GoRoute(path: RouteNames.signIn, builder: (_, _) => const SignInScreen()),
      GoRoute(path: RouteNames.signUp, builder: (_, _) => const SignUpScreen()),
      GoRoute(
        path: RouteNames.resetPassword,
        builder: (_, _) => const ResetPasswordScreen(),
      ),
      GoRoute(
        path: RouteNames.checkEmail,
        builder: (_, _) => const CheckEmailScreen(),
      ),
      GoRoute(
        path: RouteNames.newPassword,
        builder: (_, _) => const NewPasswordScreen(),
      ),
      GoRoute(
        path: RouteNames.teamGate,
        builder: (_, _) => const TeamGateScreen(),
      ),
      GoRoute(
        path: RouteNames.teamSetup,
        builder: (_, _) => const TeamSetupScreen(),
      ),
      GoRoute(
        path: RouteNames.joinTeam,
        builder: (_, _) => const JoinTeamScreen(),
      ),
      GoRoute(
        path: RouteNames.joinedTeamPattern,
        builder: (_, state) =>
            JoinedTeamScreen(teamId: state.pathParameters['teamId']!),
      ),
      GoRoute(
        path: RouteNames.teamSwitcher,
        builder: (_, _) => const TeamSwitcherScreen(),
      ),
      GoRoute(
        path: RouteNames.teamMembersPattern,
        builder: (_, state) =>
            TeamAndRolesScreen(teamId: state.pathParameters['teamId']!),
      ),
      GoRoute(
        path: RouteNames.invitePattern,
        builder: (_, state) =>
            InviteMembersScreen(teamId: state.pathParameters['teamId']!),
      ),
      GoRoute(
        path: RouteNames.teamSettingsPattern,
        builder: (_, state) =>
            TeamSettingsScreen(teamId: state.pathParameters['teamId']!),
      ),
      GoRoute(
        path: RouteNames.rolesInfo,
        builder: (_, _) => const RolesInfoScreen(),
      ),
      GoRoute(path: RouteNames.alerts, builder: (_, _) => const AlertsScreen()),
      GoRoute(
        path: RouteNames.profileSettings,
        builder: (_, _) => const ProfileSettingsScreen(),
      ),
      GoRoute(
        path: RouteNames.newTask,
        builder: (_, _) => const TaskFormScreen(),
      ),
      GoRoute(
        path: RouteNames.taskDetailPattern,
        builder: (_, state) =>
            TaskDetailScreen(taskId: state.pathParameters['taskId']!),
      ),
      GoRoute(
        path: RouteNames.taskEditPattern,
        builder: (_, state) =>
            TaskFormScreen(taskId: state.pathParameters['taskId']!),
      ),
      buildTabShellRoute(
        home: (_) => const TeamDashboardScreen(),
        tasks: (context) {
          final uri = GoRouterState.of(context).uri;
          return TasksScreen(
            initialMemberId: uri.queryParameters['memberId'],
            showEveryone: uri.queryParameters['scope'] == 'everyone',
          );
        },
        progress: (_) => const ProgressScreen(),
      ),
      // Screens still to come (M's own), until they land.
      for (final path in <String>[RouteNames.changePassword])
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

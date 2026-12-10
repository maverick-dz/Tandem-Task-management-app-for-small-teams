import 'package:flutter/material.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/router/app_shell.dart';
import 'package:tandem/core/router/navigation.dart';
import 'package:tandem/core/router/route_guard.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/router/team_tab.dart';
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
import 'package:tandem/features/settings/presentation/screens/change_password_screen.dart';

typedef _PatternRouteBuilder = Widget Function(
  BuildContext context,
  Map<String, String> params,
  Uri uri,
);

/// Imperative router on Flutter's [Navigator] with centralized guard redirects.
class AppRouter {
  AppRouter({
    required this.readAuth,
    required this.readTeam,
    required this.readReminderPromptSeen,
    this.homeBuilder,
    this.tasksBuilder,
    this.progressBuilder,
    this.teamMembersBuilder,
    this.inviteBuilder,
    Map<String, WidgetBuilder>? overrides,
    GlobalKey<NavigatorState>? navigatorKey,
    LocationObserver? observer,
  }) : _overrides = overrides ?? const <String, WidgetBuilder>{},
       navigatorKey = navigatorKey ?? GlobalKey<NavigatorState>(),
       observer = observer ?? LocationObserver();

  final AuthState Function() readAuth;
  final ActiveTeamState Function() readTeam;
  final bool Function() readReminderPromptSeen;
  final WidgetBuilder? homeBuilder;
  final WidgetBuilder? tasksBuilder;
  final WidgetBuilder? progressBuilder;
  final Widget Function(BuildContext context, String teamId)?
  teamMembersBuilder;
  final Widget Function(BuildContext context, String teamId)? inviteBuilder;
  final Map<String, WidgetBuilder> _overrides;

  final GlobalKey<NavigatorState> navigatorKey;
  final LocationObserver observer;

  /// Follows [redirectFor] up to 5 hops and returns the resolved location.
  String redirect(String location) {
    var current = location.isEmpty ? RouteNames.splash : location;
    for (var i = 0; i < 5; i++) {
      final next = redirectFor(
        auth: readAuth(),
        team: readTeam(),
        location: current,
        reminderPromptSeen: readReminderPromptSeen(),
      );
      if (next == null || next == current) return current;
      current = next;
    }
    return current;
  }

  /// Re-evaluates the guard for the currently visible page route.
  void refresh() {
    final current = observer.currentLocation;
    if (current == null) return;
    final target = redirect(current);
    if (target == current) return;
    final navigator = navigatorKey.currentState;
    if (navigator == null || !navigator.mounted) return;
    navigator.pushNamedAndRemoveUntil<void>(target, (_) => false);
  }

  List<Route<dynamic>> onGenerateInitialRoutes(String initialRoute) {
    return <Route<dynamic>>[onGenerateRoute(RouteSettings(name: initialRoute))];
  }

  Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final requested = settings.name == null || settings.name!.isEmpty
        ? RouteNames.splash
        : settings.name!;
    final resolved = redirect(requested);
    final uri = Uri.parse(resolved);
    final path = uri.path.isEmpty ? RouteNames.splash : uri.path;
    final routeSettings = RouteSettings(
      name: resolved,
      arguments: settings.arguments,
    );

    final builder =
        _matchFixed(path, resolved, uri) ?? _matchPattern(path, uri);
    final pageBuilder = builder ?? (_) => _Placeholder(path: resolved);

    if (_isTabSwap(path)) {
      return PageRouteBuilder<void>(
        settings: routeSettings,
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (context, _, _) => pageBuilder(context),
      );
    }

    return MaterialPageRoute<void>(
      settings: routeSettings,
      builder: pageBuilder,
    );
  }

  bool _isTabPath(String path) => AppShell.tabPaths.contains(path);

  bool _isTabSwap(String targetPath) {
    final current = observer.currentLocation;
    if (current == null) return false;
    final currentPath = Uri.parse(current).path;
    return _isTabPath(currentPath) && _isTabPath(targetPath);
  }

  WidgetBuilder? _matchFixed(String path, String resolved, Uri uri) {
    final override = _overrides[path];
    if (override != null) return override;

    return switch (path) {
      RouteNames.splash => (_) => const SplashScreen(),
      RouteNames.onboarding => (_) => const OnboardingScreen(),
      RouteNames.privacy => (_) => const PrivacyConsentScreen(),
      RouteNames.privacyPolicy => (_) => const PrivacyPolicyScreen(),
      RouteNames.allowReminders => (_) => const AllowRemindersScreen(),
      RouteNames.language => (_) => const LanguageScreen(),
      RouteNames.editProfile => (_) => const EditProfileScreen(),
      RouteNames.feedback => (_) => const FeedbackScreen(),
      RouteNames.signIn => (_) => const SignInScreen(),
      RouteNames.signUp => (_) => const SignUpScreen(),
      RouteNames.resetPassword => (_) => const ResetPasswordScreen(),
      RouteNames.checkEmail => (_) => const CheckEmailScreen(),
      RouteNames.newPassword => (_) => const NewPasswordScreen(),
      RouteNames.teamGate => (_) => const TeamGateScreen(),
      RouteNames.teamSetup => (_) => const TeamSetupScreen(),
      RouteNames.joinTeam => (_) => const JoinTeamScreen(),
      RouteNames.teamSwitcher => (_) => const TeamSwitcherScreen(),
      RouteNames.rolesInfo => (_) => const RolesInfoScreen(),
      RouteNames.alerts => (_) => const AlertsScreen(),
      RouteNames.profileSettings => (_) => const ProfileSettingsScreen(),
      RouteNames.newTask => (_) => const TaskFormScreen(),
      RouteNames.changePassword => (_) => const ChangePasswordScreen(),
      RouteNames.home => (context) => AppShell(
        location: resolved,
        child: homeBuilder?.call(context) ?? const TeamDashboardScreen(),
      ),
      RouteNames.tasks => (context) => AppShell(
        location: resolved,
        child:
            tasksBuilder?.call(context) ??
            TasksScreen(
              initialMemberId: uri.queryParameters['memberId'],
              showEveryone: uri.queryParameters['scope'] == 'everyone',
            ),
      ),
      RouteNames.progress => (context) => AppShell(
        location: resolved,
        child: progressBuilder?.call(context) ?? const ProgressScreen(),
      ),
      RouteNames.teamTab => (_) => AppShell(
        location: resolved,
        child: const TeamTab(),
      ),
      _ => null,
    };
  }

  WidgetBuilder? _matchPattern(String path, Uri uri) {
    for (final entry in _patternRoutes.entries) {
      final params = matchPattern(path, entry.key);
      if (params != null) {
        if (entry.key == RouteNames.teamMembersPattern &&
            teamMembersBuilder != null) {
          return (context) => teamMembersBuilder!(context, params['teamId']!);
        }
        if (entry.key == RouteNames.invitePattern && inviteBuilder != null) {
          return (context) => inviteBuilder!(context, params['teamId']!);
        }
        return (context) => entry.value(context, params, uri);
      }
    }
    return null;
  }

  static final Map<String, _PatternRouteBuilder> _patternRoutes =
      <String, _PatternRouteBuilder>{
        RouteNames.boardPattern: (_, params, _) =>
            BoardScreen(teamId: params['teamId']!),
        RouteNames.joinedTeamPattern: (_, params, _) =>
            JoinedTeamScreen(teamId: params['teamId']!),
        RouteNames.teamMembersPattern: (_, params, _) =>
            TeamAndRolesScreen(teamId: params['teamId']!),
        RouteNames.invitePattern: (_, params, _) =>
            InviteMembersScreen(teamId: params['teamId']!),
        RouteNames.teamSettingsPattern: (_, params, _) =>
            TeamSettingsScreen(teamId: params['teamId']!),
        RouteNames.taskDetailPattern: (_, params, _) =>
            TaskDetailScreen(taskId: params['taskId']!),
        RouteNames.taskEditPattern: (_, params, _) =>
            TaskFormScreen(taskId: params['taskId']!),
      };
}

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

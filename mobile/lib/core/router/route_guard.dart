import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/permissions/permission.dart';
import 'package:tandem/core/permissions/role_permissions.dart';
import 'package:tandem/core/router/route_names.dart';

/// Public screens: reachable signed in or out.
const List<String> _publicPatterns = <String>[
  RouteNames.splash,
  RouteNames.onboarding,
  RouteNames.privacy,
  RouteNames.privacyPolicy,
  RouteNames.language,
  RouteNames.signIn,
  RouteNames.signUp,
  RouteNames.resetPassword,
  RouteNames.checkEmail,
  RouteNames.newPassword,
];

/// Public screens that make no sense once signed in.
const List<String> _signedOutOnlyPatterns = <String>[
  RouteNames.signIn,
  RouteNames.signUp,
  RouteNames.resetPassword,
  RouteNames.checkEmail,
  RouteNames.newPassword,
];

/// Screens that need an active team.
const List<String> _teamPatterns = <String>[
  RouteNames.home,
  RouteNames.tasks,
  RouteNames.progress,
  RouteNames.teamTab,
  RouteNames.newTask,
  RouteNames.taskDetailPattern,
  RouteNames.taskEditPattern,
  RouteNames.boardPattern,
  RouteNames.teamMembersPattern,
  RouteNames.rolesInfo,
  RouteNames.invitePattern,
  RouteNames.teamSettingsPattern,
];

/// Team screens that also need a permission.
const Map<String, Permission> _permissionByPattern = <String, Permission>{
  RouteNames.invitePattern: Permission.manageMembers,
  RouteNames.teamSettingsPattern: Permission.manageTeam,
};

List<String> _segments(String path) =>
    path.split('/').where((s) => s.isNotEmpty).toList();

/// Whether [path] fits [pattern], where `:name` stands for any one segment.
bool _matches(String path, String pattern) {
  final a = _segments(path);
  final b = _segments(pattern);
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (!b[i].startsWith(':') && a[i] != b[i]) return false;
  }
  return true;
}

String? _teamIdOf(String path) {
  final parts = _segments(path);
  return parts.length >= 2 ? parts[1] : null;
}

String? _firstMatch(String path, Iterable<String> patterns) {
  for (final pattern in patterns) {
    if (_matches(path, pattern)) return pattern;
  }
  return null;
}

/// Where to send the person instead of [location], or null to let them in.
///
/// A pure function, evaluated top to bottom. It never replaces the splash
/// logic (`nextRouteAfterSplash`) and it is UX only: the backend is the real
/// authority.
///
/// [reminderPromptSeen] is `AppSettings.reminderPromptSeen`. A person who has
/// just signed in or signed up lands on the reminders prompt first when it was
/// never shown, then on home (contract U-09). It defaults to true so callers
/// that do not care keep the plain "go home" behaviour.
String? redirectFor({
  required AuthState auth,
  required ActiveTeamState team,
  required String location,
  bool reminderPromptSeen = true,
}) {
  final path = Uri.parse(location).path;

  // 1. Public routes are always allowed, except sign-in style screens once
  //    signed in.
  if (_firstMatch(path, _publicPatterns) != null) {
    if (auth.isSignedIn && _firstMatch(path, _signedOutOnlyPatterns) != null) {
      return reminderPromptSeen ? RouteNames.home : RouteNames.allowReminders;
    }
    return null;
  }

  // 2. Everything else needs a signed-in person.
  if (!auth.isSignedIn) return RouteNames.signIn;

  // 3 to 5. Team screens need a team, and some need a permission.
  final teamPattern = _firstMatch(path, _teamPatterns);
  if (teamPattern == null) return null; // account-level screen

  switch (team.status) {
    case ActiveTeamStatus.unresolved:
      return RouteNames.teamGate;
    case ActiveTeamStatus.none:
      return RouteNames.teamSetup;
    case ActiveTeamStatus.selected:
      final needed = _permissionByPattern[teamPattern];
      if (needed == null) return null;
      final urlTeamId = _teamIdOf(path);
      final allowed = urlTeamId == team.teamId && can(team.role, needed);
      if (allowed || urlTeamId == null) return null;
      return RouteNames.teamMembers(urlTeamId);
  }
}

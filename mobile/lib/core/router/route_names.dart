/// Route names are the contract between features: a feature navigates with
/// these constants and never imports another feature's screens.
///
/// Created by M for the screens M builds. R owns this folder and extends it.
abstract final class RouteNames {
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String privacy = '/privacy';
  static const String privacyPolicy = '/privacy/policy';
  static const String allowReminders = '/allow-reminders';
  static const String signIn = '/sign-in';
  static const String signUp = '/sign-up';
  static const String home = '/home';
  static const String newTask = '/tasks/new';
  static const String taskDetailPattern = '/tasks/:taskId';
  static const String taskEditPattern = '/tasks/:taskId/edit';

  static String taskDetail(String taskId) => '/tasks/$taskId';

  static String taskEdit(String taskId) => '/tasks/$taskId/edit';

  // ---- The four tabs (R builds the shell; N supplies the bodies) ----
  static const String tasks = '/tasks';
  static const String progress = '/progress';

  /// The Team tab: Team and roles of the active team.
  static const String teamTab = '/team';

  static const String profileSettings = '/settings';
  static const String language = '/settings/language';
  static const String editProfile = '/settings/profile';
  static const String changePassword = '/settings/password';
  static const String feedback = '/settings/feedback';

  /// `/teams/:teamId/board`
  static const String boardPattern = '/teams/:teamId/board';

  static String board(String teamId) => '/teams/$teamId/board';

  // ---- R: password reset (public) ----
  static const String resetPassword = '/reset-password';
  static const String checkEmail = '/reset-password/check-email';
  static const String newPassword = '/reset-password/new';

  // ---- R: teams ----

  /// Loads the person's teams after sign-in, then moves on.
  static const String teamGate = '/team/gate';
  static const String teamSetup = '/team/setup';
  static const String joinTeam = '/team/join';
  static const String teamSwitcher = '/team/switch';
  static const String rolesInfo = '/team/roles-info';

  /// `/teams/:teamId/joined`
  static const String joinedTeamPattern = '/teams/:teamId/joined';

  /// `/teams/:teamId/members`
  static const String teamMembersPattern = '/teams/:teamId/members';

  /// `/teams/:teamId/invite`
  static const String invitePattern = '/teams/:teamId/invite';

  /// `/teams/:teamId/settings`
  static const String teamSettingsPattern = '/teams/:teamId/settings';

  static String joinedTeam(String teamId) => '/teams/$teamId/joined';

  static String teamMembers(String teamId) => '/teams/$teamId/members';

  static String invite(String teamId) => '/teams/$teamId/invite';

  static String teamSettings(String teamId) => '/teams/$teamId/settings';

  // ---- R: alerts ----
  static const String alerts = '/alerts';
}

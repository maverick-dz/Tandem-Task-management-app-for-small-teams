/// Per-feature Mock vs Cached/API switches.
///
/// Each flag defaults to `true` (use Mock) until the corresponding backend
/// feature is ready. Override at build time with:
/// `--dart-define=USE_MOCK_<FEATURE>=false`.
class AppConfig {
  const AppConfig._();

  static const bool useMockAuth = bool.fromEnvironment(
    'USE_MOCK_AUTH',
    defaultValue: false,
  );
  static const bool useMockPasswordReset = bool.fromEnvironment(
    'USE_MOCK_PASSWORD_RESET',
    defaultValue: false,
  );
  static const bool useMockTeams = bool.fromEnvironment(
    'USE_MOCK_TEAMS',
    defaultValue: false,
  );
  static const bool useMockTasks = bool.fromEnvironment(
    'USE_MOCK_TASKS',
    defaultValue: false,
  );
  static const bool useMockAlerts = bool.fromEnvironment(
    'USE_MOCK_ALERTS',
    defaultValue: false,
  );
  static const bool useMockProfile = bool.fromEnvironment(
    'USE_MOCK_PROFILE',
    defaultValue: false,
  );
  static const bool useMockFeedback = bool.fromEnvironment(
    'USE_MOCK_FEEDBACK',
    defaultValue: false,
  );
  static const bool useMockBoard = bool.fromEnvironment(
    'USE_MOCK_BOARD',
    defaultValue: false,
  );
}

import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/data/task_repository.dart';
import 'package:tandem/core/mock/fixtures/demo_fixtures.dart';
import 'package:tandem/core/mock/mock_clock.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/mock_ids.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/core/network/api_client.dart';
import 'package:tandem/core/network/connectivity.dart';
import 'package:tandem/core/network/session.dart';
import 'package:tandem/core/network/unauthorized_signal.dart';
import 'package:tandem/core/notifications/push_gateway.dart';
import 'package:tandem/core/notifications/push_registration.dart';
import 'package:tandem/core/storage/app_settings.dart';
import 'package:tandem/core/storage/json_cache.dart';
import 'package:tandem/core/storage/settings_cubit.dart';
import 'package:tandem/core/storage/settings_store.dart';
import 'package:tandem/core/storage/token_storage.dart';
import 'package:tandem/features/auth/data/auth_repository.dart';
import 'package:tandem/features/auth/data/mock_auth_repository.dart';
import 'package:tandem/features/notifications/data/alerts_repository.dart';
import 'package:tandem/features/notifications/data/mock_alerts_repository.dart';
import 'package:tandem/features/settings/data/consent_sync.dart';
import 'package:tandem/features/settings/data/feedback_repository.dart';
import 'package:tandem/features/settings/data/profile_repository.dart';
import 'package:tandem/features/tasks/data/board_repository.dart';
import 'package:tandem/features/tasks/data/mock_board_repository.dart';
import 'package:tandem/features/teams/data/mock_team_repository.dart';
import 'package:tandem/features/teams/data/team_repository.dart';
import 'package:tandem/features/settings/data/mock_feedback_repository.dart';
import 'package:tandem/features/settings/data/mock_profile_repository.dart';

DateTime _defaultAlertsNow() => DateTime.now().toUtc();

/// Composition root built once in `main()`, picking mock vs real adapters and
/// accepting overrides for widget and unit tests.
class AppDependencies {
  AppDependencies({
    this.initialSettings = const AppSettings(),
    SettingsStore? settingsStore,
    TokenStorage? tokenStorage,
    JsonCache? jsonCache,
    MockClock? mockClock,
    MockIdGenerator? mockIds,
    MockControls? mockControls,
    MockStore? mockStore,
    UnauthorizedSignal? unauthorizedSignal,
    Dio? dio,
    PushGateway? pushGateway,
    PushRegistration? pushRegistration,
    AuthRepository? authRepository,
    TeamRepository? teamRepository,
    AlertsRepository? alertsRepository,
    TaskRepository? taskRepository,
    BoardRepository? boardRepository,
    ProfileRepository? profileRepository,
    FeedbackRepository? feedbackRepository,
    this.consentSync,
    DateTime Function()? alertsNow,
    this.isOnlineStream,
    this.initialOnline = true,
    this.settingsCubit,
    this.sessionCubit,
    this.authCubit,
    this.activeTeamCubit,
    this.connectivityCubit,
  }) : settingsStore = settingsStore ?? SharedPreferencesSettingsStore(),
       tokenStorage = tokenStorage ?? SecureTokenStorage(),
       jsonCache = jsonCache ?? SharedPreferencesJsonCache(),
       mockClock = mockClock ?? const SystemMockClock(),
       mockIds = mockIds ?? MockIdGenerator(),
       mockControls = mockControls ?? MockControls.fromEnvironment(),
       unauthorizedSignal =
           unauthorizedSignal ??
           (tokenStorage == null
               ? ApiClient.getInstance().unauthorizedSignal
               : UnauthorizedSignal()),
       pushGateway =
           pushGateway ??
           (pushEnabled ? FirebasePushGateway() : const NoopPushGateway()),
       alertsNow = alertsNow ?? _defaultAlertsNow {
    if (mockStore != null) {
      this.mockStore = mockStore;
    } else {
      final created = MockStore(clock: this.mockClock, ids: this.mockIds);
      seedDemoFixtures(created);
      this.mockStore = created;
    }
    this.dio =
        dio ??
        (tokenStorage == null && unauthorizedSignal == null
            ? ApiClient.getInstance().dio
            : buildAppDio(
                tokenStorage: this.tokenStorage,
                unauthorizedSignal: this.unauthorizedSignal,
              ));
    this.pushRegistration =
        pushRegistration ??
        PushRegistration(
          dio: this.dio,
          gateway: this.pushGateway,
          platform: defaultTargetPlatform == TargetPlatform.iOS
              ? 'ios'
              : 'android',
        );
    final useIsolatedMock = mockStore != null || mockControls != null;
    this.authRepository =
        authRepository ??
        (useIsolatedMock
            ? MockAuthRepository(
                store: this.mockStore,
                controls: this.mockControls,
              )
            : AuthRepository.getInstance());
    this.teamRepository =
        teamRepository ??
        (useIsolatedMock
            ? MockTeamRepository(
                store: this.mockStore,
                controls: this.mockControls,
              )
            : TeamRepository.getInstance());
    this.alertsRepository =
        alertsRepository ??
        (useIsolatedMock
            ? MockAlertsRepository(
                store: this.mockStore,
                controls: this.mockControls,
              )
            : AlertsRepository.getInstance());
    this.taskRepository =
        taskRepository ??
        (useIsolatedMock
            ? MockTaskRepository(
                store: this.mockStore,
                controls: this.mockControls,
              )
            : TaskRepository.getInstance());
    this.boardRepository =
        boardRepository ??
        (useIsolatedMock
            ? BoardMockRepo(store: this.mockStore, controls: this.mockControls)
            : BoardRepository.getInstance());
    this.profileRepository =
        profileRepository ??
        (useIsolatedMock
            ? ProfileMockRepo(
                store: this.mockStore,
                controls: this.mockControls,
              )
            : ProfileRepository.getInstance());
    this.feedbackRepository =
        feedbackRepository ??
        (useIsolatedMock
            ? FeedbackMockRepo(controls: this.mockControls)
            : FeedbackRepository.getInstance());
  }

  final AppSettings initialSettings;
  final SettingsStore settingsStore;
  final TokenStorage tokenStorage;
  final JsonCache jsonCache;
  final MockClock mockClock;
  final MockIdGenerator mockIds;
  final MockControls mockControls;
  late final MockStore mockStore;
  final UnauthorizedSignal unauthorizedSignal;
  late final Dio dio;
  final PushGateway pushGateway;
  late final PushRegistration pushRegistration;

  late final AuthRepository authRepository;
  late final TeamRepository teamRepository;
  late final AlertsRepository alertsRepository;
  late final TaskRepository taskRepository;
  late final BoardRepository boardRepository;
  late final ProfileRepository profileRepository;
  late final FeedbackRepository feedbackRepository;
  final ConsentSync? consentSync;
  final DateTime Function() alertsNow;

  final Stream<bool>? isOnlineStream;
  final bool initialOnline;

  final SettingsCubit? settingsCubit;
  final SessionCubit? sessionCubit;
  final AuthCubit? authCubit;
  final ActiveTeamCubit? activeTeamCubit;
  final ConnectivityCubit? connectivityCubit;

  Future<void> dispose() => unauthorizedSignal.dispose();
}

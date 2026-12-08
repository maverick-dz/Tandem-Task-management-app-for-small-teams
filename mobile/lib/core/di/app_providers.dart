import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/data/task_repository.dart';
import 'package:tandem/core/data/task_store.dart';
import 'package:tandem/core/di/app_dependencies.dart';
import 'package:tandem/core/mock/mock_clock.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/mock_ids.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/core/network/connectivity.dart';
import 'package:tandem/core/network/current_user.dart';
import 'package:tandem/core/network/session.dart';
import 'package:tandem/core/network/unauthorized_signal.dart';
import 'package:tandem/core/notifications/push_gateway.dart';
import 'package:tandem/core/notifications/push_registration.dart';
import 'package:tandem/core/storage/json_cache.dart';
import 'package:tandem/core/storage/settings_cubit.dart';
import 'package:tandem/core/storage/settings_store.dart';
import 'package:tandem/core/storage/token_storage.dart';
import 'package:tandem/features/auth/data/auth_repository.dart';
import 'package:tandem/features/auth/presentation/state/password_changed_notice.dart';
import 'package:tandem/features/auth/presentation/state/password_reset_controller.dart';
import 'package:tandem/features/notifications/data/alerts_repository.dart';
import 'package:tandem/features/notifications/presentation/state/alerts_controller.dart';
import 'package:tandem/features/settings/data/consent_sync.dart';
import 'package:tandem/features/settings/data/feedback_repository.dart';
import 'package:tandem/features/settings/data/profile_repository.dart';
import 'package:tandem/features/tasks/data/board_repository.dart';
import 'package:tandem/features/teams/data/team_repository.dart';
import 'package:tandem/features/teams/presentation/state/my_teams_controller.dart';

/// Provides repositories and app-lifetime Cubits from [AppDependencies].
class AppProviders extends StatelessWidget {
  const AppProviders({
    required this.dependencies,
    required this.child,
    super.key,
  });

  final AppDependencies dependencies;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final d = dependencies;
    return MultiRepositoryProvider(
      providers: <RepositoryProvider<dynamic>>[
        RepositoryProvider<AppDependencies>.value(value: d),
        RepositoryProvider<SettingsStore>.value(value: d.settingsStore),
        RepositoryProvider<TokenStorage>.value(value: d.tokenStorage),
        RepositoryProvider<JsonCache>.value(value: d.jsonCache),
        RepositoryProvider<MockClock>.value(value: d.mockClock),
        RepositoryProvider<MockIdGenerator>.value(value: d.mockIds),
        RepositoryProvider<MockControls>.value(value: d.mockControls),
        RepositoryProvider<MockStore>.value(value: d.mockStore),
        RepositoryProvider<UnauthorizedSignal>.value(
          value: d.unauthorizedSignal,
        ),
        RepositoryProvider<Dio>.value(value: d.dio),
        RepositoryProvider<PushGateway>.value(value: d.pushGateway),
        RepositoryProvider<PushRegistration>.value(value: d.pushRegistration),
        RepositoryProvider<AuthRepository>.value(value: d.authRepository),
        RepositoryProvider<TeamRepository>.value(value: d.teamRepository),
        RepositoryProvider<AlertsRepository>.value(value: d.alertsRepository),
        RepositoryProvider<TaskRepository>.value(value: d.taskRepository),
        RepositoryProvider<BoardRepository>.value(value: d.boardRepository),
        RepositoryProvider<ProfileRepository>.value(value: d.profileRepository),
        RepositoryProvider<FeedbackRepository>.value(
          value: d.feedbackRepository,
        ),
      ],
      child: MultiBlocProvider(
        providers: <BlocProvider<dynamic>>[
          BlocProvider<SettingsCubit>(
            lazy: false,
            create: (_) =>
                d.settingsCubit ??
                SettingsCubit(
                  store: d.settingsStore,
                  initial: d.initialSettings,
                ),
          ),
          BlocProvider<SessionCubit>(
            lazy: false,
            create: (_) =>
                d.sessionCubit ??
                SessionCubit(
                  tokenStorage: d.tokenStorage,
                  pushRegistration: d.pushRegistration,
                  unauthorizedStream: d.unauthorizedSignal.stream,
                ),
          ),
          BlocProvider<AuthCubit>(
            lazy: false,
            create: (context) =>
                d.authCubit ??
                AuthCubit(
                  settings: context.read<SettingsCubit>(),
                  store: d.mockStore,
                ),
          ),
          BlocProvider<ActiveTeamCubit>(
            lazy: false,
            create: (context) =>
                d.activeTeamCubit ??
                ActiveTeamCubit(authCubit: context.read<AuthCubit>()),
          ),
          BlocProvider<ConnectivityCubit>(
            create: (_) =>
                d.connectivityCubit ??
                ConnectivityCubit(
                  stream: d.isOnlineStream,
                  initialOnline: d.initialOnline,
                ),
          ),
          BlocProvider<CurrentUserCubit>(
            create: (context) => CurrentUserCubit(
              profileRepository: d.profileRepository,
              authCubit: context.read<AuthCubit>(),
            ),
          ),
          BlocProvider<TaskStoreCubit>(
            create: (context) => TaskStoreCubit(
              repository: d.taskRepository,
              authCubit: context.read<AuthCubit>(),
              activeTeamCubit: context.read<ActiveTeamCubit>(),
            ),
          ),
          BlocProvider<ActiveTeamMembersCubit>(
            create: (context) => ActiveTeamMembersCubit(
              repository: d.taskRepository,
              authCubit: context.read<AuthCubit>(),
              activeTeamCubit: context.read<ActiveTeamCubit>(),
            ),
          ),
          BlocProvider<PasswordResetCubit>(
            create: (context) => PasswordResetCubit(
              repository: d.authRepository,
              authCubit: context.read<AuthCubit>(),
            ),
          ),
          BlocProvider<PasswordChangedNoticeCubit>(
            create: (_) => PasswordChangedNoticeCubit(),
          ),
          BlocProvider<MyTeamsCubit>(
            create: (context) => MyTeamsCubit(
              repository: d.teamRepository,
              authCubit: context.read<AuthCubit>(),
              activeTeamCubit: context.read<ActiveTeamCubit>(),
            ),
          ),
          BlocProvider<AlertsCubit>(
            create: (context) => AlertsCubit(
              repository: d.alertsRepository,
              authCubit: context.read<AuthCubit>(),
            ),
          ),
        ],
        child: RepositoryProvider<ConsentSync>(
          create: (context) =>
              d.consentSync ??
              ConsentSync(
                readSettings: () => context.read<SettingsCubit>().state,
                profileRepository: d.profileRepository,
              ),
          child: child,
        ),
      ),
    );
  }
}

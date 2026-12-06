import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/network/session.dart';
import 'package:tandem/core/router/app_router.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/storage/settings_cubit.dart';
import 'package:tandem/core/theme/app_theme.dart';
import 'package:tandem/features/auth/data/auth_repository.dart';
import 'package:tandem/l10n/app_localizations.dart';

/// The app: router, theme, and the language (the phone's, or the one chosen).
class TandemApp extends StatefulWidget {
  const TandemApp({
    super.key,
    this.router,
    this.initialRoute = RouteNames.splash,
  });

  final AppRouter? router;
  final String initialRoute;

  @override
  State<TandemApp> createState() => _TandemAppState();
}

class _TandemAppState extends State<TandemApp> {
  late final AppRouter _router;

  @override
  void initState() {
    super.initState();
    _router =
        widget.router ??
        AppRouter(
          readAuth: () => context.read<AuthCubit>().state,
          readTeam: () => context.read<ActiveTeamCubit>().state,
          readReminderPromptSeen: () =>
              context.read<SettingsCubit>().state.reminderPromptSeen,
        );
  }

  @override
  Widget build(BuildContext context) {
    final code = context.select<SettingsCubit, String?>(
      (c) => c.state.forcedLanguageCode,
    );
    return MultiBlocListener(
      listeners: [
        BlocListener<AuthCubit, AuthState>(
          listener: (context, _) => _router.refresh(),
        ),
        BlocListener<ActiveTeamCubit, ActiveTeamState>(
          listener: (context, _) => _router.refresh(),
        ),
        BlocListener<SessionCubit, SessionState>(
          listener: (context, session) {
            if (session.signedIn) return;
            final authCubit = context.read<AuthCubit>();
            if (!authCubit.state.isSignedIn) return;
            authCubit.signOut();
            unawaited(context.read<AuthRepository>().signOut());
          },
        ),
      ],
      child: MaterialApp(
        navigatorKey: _router.navigatorKey,
        navigatorObservers: <NavigatorObserver>[_router.observer],
        initialRoute: widget.initialRoute,
        onGenerateInitialRoutes: _router.onGenerateInitialRoutes,
        onGenerateRoute: _router.onGenerateRoute,
        locale: code == null ? null : Locale(code),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        onGenerateTitle: (context) => AppLocalizations.of(context)!.appName,
        theme: buildAppTheme(code ?? 'en'),
        // The fonts follow the language actually in use, also when it is the phone's.
        builder: (context, child) => Theme(
          data: buildAppTheme(Localizations.localeOf(context).languageCode),
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    );
  }
}

import 'dart:async';

import 'package:app_links/app_links.dart';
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
import 'package:tandem/features/auth/presentation/state/password_reset_controller.dart';
import 'package:tandem/core/notifications/push_registration.dart';
import 'package:tandem/core/router/pending_invite.dart';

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
  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _linkSub;
  String? _lastToken;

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
    _router.observer.onChanged = () => WidgetsBinding.instance
        .addPostFrameCallback((_) => _openPendingInvite());
    _linkSub = _appLinks.uriLinkStream.listen(_handleLink);
    unawaited(
      _appLinks.getInitialLink().then((uri) {
        if (uri != null) _handleLink(uri);
      }),
    );
  }

  void _handleLink(Uri uri) {
    if (uri.scheme != 'tandem') return;
    if (uri.host == 'join') {
      final code = uri.queryParameters['code'];
      if (code == null || code.isEmpty) return;
      PendingInvite.code = code;
      _openPendingInvite();
      return;
    }
    if (uri.host != 'reset') return;
    final token = uri.queryParameters['token'];
    if (token == null || token.length < 16 || token == _lastToken) return;
    _lastToken = token;
    context.read<PasswordResetCubit>().setToken(token);
    final navigator = _router.navigatorKey.currentState;
    if (navigator == null) return; // cold start: the splash reads the token
    unawaited(
      navigator.pushNamedAndRemoveUntil<void>(
        RouteNames.newPassword,
        (_) => false,
      ),
    );
  }

  void _openPendingInvite() {
    if (!mounted || PendingInvite.code == null) return;
    final navigator = _router.navigatorKey.currentState;
    final location = _router.observer.currentLocation;
    if (navigator == null || location == null) return;
    if (!context.read<AuthCubit>().state.isSignedIn) return;
    const notReady = <String>{
      RouteNames.splash,
      RouteNames.onboarding,
      RouteNames.privacy,
      RouteNames.signIn,
      RouteNames.signUp,
      RouteNames.resetPassword,
      RouteNames.checkEmail,
      RouteNames.newPassword,
      RouteNames.allowReminders,
      RouteNames.teamGate,
    };
    if (notReady.contains(Uri.parse(location).path)) return;
    unawaited(navigator.pushNamed<void>(RouteNames.joinTeam));
  }

  @override
  void dispose() {
    unawaited(_linkSub?.cancel());
    super.dispose();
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
            if (session.signedIn) {
              unawaited(
                context.read<PushRegistration>().register().catchError(
                  (Object _) {},
                ),
              );
              return;
            }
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

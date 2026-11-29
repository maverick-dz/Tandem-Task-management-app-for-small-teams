import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/network/session.dart';
import 'package:tandem/features/auth/data/auth_repository.dart';

/// Tells the router to run its redirect again.
class RouterRefresh extends ChangeNotifier {
  void refresh() => notifyListeners();
}

/// Bridges Riverpod state to go_router: whenever the signed-in person or the
/// active team changes, the guard is evaluated again.
///
/// It also carries the sign-out bridge (contract G.4, option A). The sign-out
/// dialog is M's and only calls `sessionProvider.signOut()`, which never
/// reaches R's state. So when the session reports "not signed in" while R's
/// [authStateProvider] still has someone, this clears R's state and forgets any
/// pending simulated reset. The active team resets by itself, because it
/// follows the signed-in account. The router lives as long as the app, so the
/// listener does too, and no file of M's changes.
final routerRefreshProvider = Provider<RouterRefresh>((ref) {
  final refresh = RouterRefresh();
  ref
    ..listen(authStateProvider, (_, _) => refresh.refresh())
    ..listen(activeTeamProvider, (_, _) => refresh.refresh())
    ..listen<SessionState>(sessionProvider, (_, next) {
      if (next.signedIn) return;
      if (!ref.read(authStateProvider).isSignedIn) return;
      ref.read(authStateProvider.notifier).signOut();
      // Best effort: the mock never fails here.
      ref.read(authRepositoryProvider).signOut();
    })
    ..onDispose(refresh.dispose);
  return refresh;
});

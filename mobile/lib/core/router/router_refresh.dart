import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/auth_state.dart';

/// Tells the router to run its redirect again.
class RouterRefresh extends ChangeNotifier {
  void refresh() => notifyListeners();
}

/// Bridges Riverpod state to go_router: whenever the signed-in person or the
/// active team changes, the guard is evaluated again.
final routerRefreshProvider = Provider<RouterRefresh>((ref) {
  final refresh = RouterRefresh();
  ref
    ..listen(authStateProvider, (_, _) => refresh.refresh())
    ..listen(activeTeamProvider, (_, _) => refresh.refresh())
    ..onDispose(refresh.dispose);
  return refresh;
});

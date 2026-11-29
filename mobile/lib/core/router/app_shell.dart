import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/router/team_tab.dart';
import 'package:tandem/core/theme/app_colors.dart';
import 'package:tandem/core/widgets/app_bottom_nav.dart';

/// The frame of the four tabs: Home, Tasks, Progress, Team. The page of the
/// current tab fills the space above the bottom navigation.
///
/// Owner: R (contract U-08). N supplies the bodies of Home, Tasks and
/// Progress: until then they are placeholders, and the swap is one argument of
/// [buildTabShellRoute] in `app_router.dart`.
class AppShell extends StatelessWidget {
  const AppShell({required this.location, required this.child, super.key});

  /// The current location, to tell which tab is selected.
  final String location;

  /// The page of the current tab.
  final Widget child;

  /// The path of each tab, in the order of the bottom navigation.
  static const List<String> tabPaths = <String>[
    RouteNames.home,
    RouteNames.tasks,
    RouteNames.progress,
    RouteNames.teamTab,
  ];

  /// The tab that [location] belongs to. Home when it is none of them.
  static int indexOf(String location) {
    final path = Uri.parse(location).path;
    for (var i = 0; i < tabPaths.length; i++) {
      if (path == tabPaths[i] || path.startsWith('${tabPaths[i]}/')) return i;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final current = indexOf(location);
    return Scaffold(
      backgroundColor: AppColors.paper,
      body: SizedBox.expand(child: child),
      bottomNavigationBar: AppBottomNav(
        currentIndex: current,
        onSelect: (index) {
          if (index != current) context.go(tabPaths[index]);
        },
      ),
    );
  }
}

/// The text page of a tab that has no screen yet (Tasks and Progress, which
/// are N's). A development aid, not a design.
class TabPlaceholder extends StatelessWidget {
  const TabPlaceholder({required this.path, super.key});

  final String path;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paper,
      body: Center(child: Text('${context.l10n.appName}: $path')),
    );
  }
}

/// The four tabs inside one [AppShell].
///
/// Pass [home], [tasks] or [progress] to put the real screen of a tab in. The
/// Team tab is R's: Team and roles of the active team.
///
/// Screens outside the shell (Alerts, the team switcher, Invite members and so
/// on) open on the root navigator, so they cover the bottom navigation.
ShellRoute buildTabShellRoute({
  WidgetBuilder? home,
  WidgetBuilder? tasks,
  WidgetBuilder? progress,
}) {
  return ShellRoute(
    builder: (context, state, child) =>
        AppShell(location: state.uri.toString(), child: child),
    routes: <RouteBase>[
      GoRoute(
        path: RouteNames.home,
        builder: (context, _) =>
            home?.call(context) ?? const TabPlaceholder(path: RouteNames.home),
      ),
      GoRoute(
        path: RouteNames.tasks,
        builder: (context, _) =>
            tasks?.call(context) ??
            const TabPlaceholder(path: RouteNames.tasks),
      ),
      GoRoute(
        path: RouteNames.progress,
        builder: (context, _) =>
            progress?.call(context) ??
            const TabPlaceholder(path: RouteNames.progress),
      ),
      GoRoute(
        path: RouteNames.teamTab,
        builder: (context, _) => const TeamTab(),
      ),
    ],
  );
}

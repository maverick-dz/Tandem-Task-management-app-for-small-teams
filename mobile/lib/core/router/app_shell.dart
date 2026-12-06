import 'package:flutter/material.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/router/navigation.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/theme/app_colors.dart';
import 'package:tandem/core/widgets/app_bottom_nav.dart';

/// The frame of the four tabs: Home, Tasks, Progress, Team. The page of the
/// current tab fills the space above the bottom navigation.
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
          if (index != current) context.goTo<void>(tabPaths[index]);
        },
      ),
    );
  }
}

/// The text page of a tab that has no screen yet.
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

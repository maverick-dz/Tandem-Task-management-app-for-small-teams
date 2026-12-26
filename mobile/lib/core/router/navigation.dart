import 'package:flutter/widgets.dart';

List<String> _segments(String path) =>
    path.split('/').where((s) => s.isNotEmpty).toList();

/// Matches [path] against [pattern], where `:name` captures a path segment.
/// Returns the extracted parameters map when matched, or `null` otherwise.
Map<String, String>? matchPattern(String path, String pattern) {
  final cleanPath = Uri.parse(path).path;
  final a = _segments(cleanPath);
  final b = _segments(pattern);
  if (a.length != b.length) return null;
  final params = <String, String>{};
  for (var i = 0; i < a.length; i++) {
    final segment = b[i];
    if (segment.startsWith(':')) {
      params[segment.substring(1)] = Uri.decodeComponent(a[i]);
    } else if (a[i] != segment) {
      return null;
    }
  }
  return params;
}

/// Tracks the top [PageRoute] location, ignoring dialogs and bottom sheets.
class LocationObserver extends NavigatorObserver {
  final List<PageRoute<dynamic>> _stack = <PageRoute<dynamic>>[];
  VoidCallback? onChanged;

  String? get currentLocation =>
      _stack.isEmpty ? null : _stack.last.settings.name;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute<dynamic>) {
      _stack.add(route);
    }
    onChanged?.call();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute<dynamic>) {
      _stack.remove(route);
    }
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (oldRoute is PageRoute<dynamic>) {
      final index = _stack.indexOf(oldRoute);
      if (newRoute is PageRoute<dynamic>) {
        if (index >= 0) {
          _stack[index] = newRoute;
        } else {
          _stack.add(newRoute);
        }
      } else if (index >= 0) {
        _stack.removeAt(index);
      }
    } else if (newRoute is PageRoute<dynamic>) {
      _stack.add(newRoute);
    }
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute<dynamic>) {
      _stack.remove(route);
    }
  }
}

/// Navigation helpers over Flutter's [Navigator].
extension AppNavigation on BuildContext {
  Future<T?> goTo<T extends Object?>(String location, {Object? arguments}) =>
      Navigator.of(this).pushNamedAndRemoveUntil<T>(
        location,
        (_) => false,
        arguments: arguments,
      );

  Future<T?> pushTo<T extends Object?>(String location, {Object? arguments}) =>
      Navigator.of(this).pushNamed<T>(location, arguments: arguments);

  Future<T?> replaceWith<T extends Object?, TO extends Object?>(
    String location, {
    TO? result,
    Object? arguments,
  }) => Navigator.of(
    this,
  ).pushReplacementNamed<T, TO>(location, result: result, arguments: arguments);

  void goBack<T extends Object?>([T? result]) =>
      Navigator.of(this).pop<T>(result);

  bool canGoBack() => Navigator.of(this).canPop();
}

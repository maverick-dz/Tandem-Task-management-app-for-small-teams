import 'package:flutter/material.dart';
import 'package:tandem/core/widgets/app_scaffold.dart';

/// The frame of the Alerts screen: the header with a back button and the
/// title (screen 012), and a body in a centred column.
///
/// Same layout contract as the teams and auth pages. It is a copy on purpose:
/// features must not import each other.
class AlertsPage extends StatelessWidget {
  const AlertsPage({
    required this.title,
    required this.child,
    super.key,
    this.onBack,
  });

  final String title;
  final Widget child;

  /// Null hides the back button.
  final VoidCallback? onBack;

  /// The widest the content gets on a tablet or a web window.
  static const double maxContentWidth = 520;

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: title,
      onBack: onBack,
      body: Align(
        alignment: AlignmentDirectional.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: maxContentWidth),
          child: child,
        ),
      ),
    );
  }
}

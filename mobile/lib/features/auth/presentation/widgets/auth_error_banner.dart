import 'package:flutter/material.dart';
import 'package:tandem/core/widgets/info_banner.dart';

/// A calm grey message above an auth form (wrong password, no connection).
///
/// Text plus an icon, never colour alone and never red: the theme keeps
/// trouble calm. `InfoBanner` already announces itself as a live region.
class AuthErrorBanner extends StatelessWidget {
  const AuthErrorBanner({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) =>
      InfoBanner(text: text, icon: Icons.info_outline);
}

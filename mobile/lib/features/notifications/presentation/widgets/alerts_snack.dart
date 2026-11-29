import 'package:flutter/material.dart';

/// A short message at the bottom. Feature-private: M has no shared snackbar
/// helper yet (contract request M-4). When it lands, this file is replaced.
void showAlertsSnack(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

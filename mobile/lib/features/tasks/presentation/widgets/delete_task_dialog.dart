import 'package:flutter/material.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/widgets/app_dialog.dart';

/// Screen 025: calm confirmation sheet before deleting a task.
/// Returns true when the user confirms deletion.
Future<bool?> showDeleteTaskDialog(
  BuildContext context, {
  required String taskTitle,
}) {
  final l10n = context.l10n;
  return showConfirmSheet(
    context: context,
    title: l10n.tasks_deleteTitle,
    body: l10n.tasks_deleteBody(taskTitle),
    safeLabel: l10n.tasks_deleteKeep,
    confirmLabel: l10n.tasks_deleteAction,
  );
}

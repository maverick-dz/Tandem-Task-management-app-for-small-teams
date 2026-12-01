import 'package:tandem/core/domain/enums/reminder_offset.dart';
import 'package:tandem/core/domain/enums/task_status.dart';
import 'package:tandem/core/domain/models/task_view_model.dart';
import 'package:tandem/l10n/app_localizations.dart';

String taskStatusLabel(AppLocalizations l10n, TaskStatus status) =>
    switch (status) {
      TaskStatus.todo => l10n.tasks_statusTodo,
      TaskStatus.inProgress => l10n.tasks_statusInProgress,
      TaskStatus.done => l10n.tasks_statusDone,
    };

String reminderOffsetLabel(AppLocalizations l10n, ReminderOffset offset) =>
    switch (offset) {
      ReminderOffset.onTheDay => l10n.tasks_reminderOnTheDay,
      ReminderOffset.oneDayBefore => l10n.tasks_reminderOneDayBefore,
      ReminderOffset.oneHourBefore => l10n.tasks_reminderOneHourBefore,
    };

/// "Sara, overdue", "Lina, due tomorrow", or just "Omar".
String taskOwnerLine(AppLocalizations l10n, TaskView task) {
  if (task.isOverdue) {
    return l10n.tasks_ownerWithLabel(
      task.assigneeName,
      l10n.tasks_labelOverdue,
    );
  }
  if (task.dueTomorrow) {
    return l10n.tasks_ownerWithLabel(
      task.assigneeName,
      l10n.tasks_labelDueTomorrow,
    );
  }
  return task.assigneeName;
}

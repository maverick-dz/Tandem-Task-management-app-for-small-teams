/// What an alert is about. Mirrors the Neon enum `notification_type`.
enum NotificationType {
  taskAssigned('task_assigned'),
  taskReminder('task_reminder'),
  taskOverdue('task_overdue'),
  taskCompleted('task_completed'),
  memberJoined('member_joined'),
  weeklySummary('weekly_summary');

  const NotificationType(this.apiValue);

  /// The value the API and the database use.
  final String apiValue;

  /// Throws [FormatException] for an unknown value.
  static NotificationType fromApi(String value) {
    for (final type in values) {
      if (type.apiValue == value) return type;
    }
    throw FormatException('Unknown notification type: $value');
  }

  /// Returns null for null or an unknown value.
  static NotificationType? tryFromApi(String? value) {
    if (value == null) return null;
    for (final type in values) {
      if (type.apiValue == value) return type;
    }
    return null;
  }
}

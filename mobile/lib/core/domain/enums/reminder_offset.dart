/// When a task reminder fires before the deadline.
enum ReminderOffset {
  onTheDay('on_day'),
  oneDayBefore('one_day_before'),
  oneHourBefore('one_hour_before');

  const ReminderOffset(this.apiValue);

  static const ReminderOffset defaultValue = ReminderOffset.oneDayBefore;

  final String apiValue;

  static ReminderOffset fromApi(String value) {
    for (final offset in values) {
      if (offset.apiValue == value) return offset;
    }
    throw FormatException('Unknown reminder offset: $value');
  }

  static ReminderOffset? tryFromApi(String? value) {
    if (value == null) return null;
    for (final offset in values) {
      if (offset.apiValue == value) return offset;
    }
    return null;
  }
}

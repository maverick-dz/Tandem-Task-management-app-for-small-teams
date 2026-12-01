/// A task is To do, In progress or Done (spec F4).
enum TaskStatus {
  todo('todo'),
  inProgress('in_progress'),
  done('done');

  const TaskStatus(this.apiValue);

  /// The value the API uses.
  final String apiValue;

  static TaskStatus fromApi(String value) {
    for (final status in values) {
      if (status.apiValue == value) return status;
    }
    throw FormatException('Unknown task status: $value');
  }
}

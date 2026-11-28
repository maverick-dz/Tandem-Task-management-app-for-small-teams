/// The time source of the mock layer. Mock code never calls `DateTime.now()`
/// directly, so tests can set the time and expiry can be tested.
///
/// All times are UTC. Screens convert to local time for display.
abstract interface class MockClock {
  DateTime now();
}

/// The real time.
class SystemMockClock implements MockClock {
  const SystemMockClock();

  @override
  DateTime now() => DateTime.now().toUtc();
}

/// A clock that only moves when told to, for tests and demos.
class ManualMockClock implements MockClock {
  ManualMockClock(DateTime start) : _now = start.toUtc();

  DateTime _now;

  @override
  DateTime now() => _now;

  /// Moves the clock forward (or back, with a negative [duration]).
  void advance(Duration duration) => _now = _now.add(duration);

  /// Sets the clock to [value].
  void set(DateTime value) => _now = value.toUtc();
}

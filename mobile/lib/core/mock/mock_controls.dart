import 'package:tandem/core/network/api_error.dart';

const int _defaultLatencyMs = int.fromEnvironment(
  'MOCK_LATENCY_MS',
  defaultValue: 350,
);
const bool _envFailNetwork = bool.fromEnvironment('MOCK_FAIL_NETWORK');

/// Makes the mock repositories feel like a network, so loading and error
/// states can be seen and tested.
///
/// Build flags, in the style of `API_BASE_URL` and `PUSH_ENABLED`:
/// `--dart-define=MOCK_LATENCY_MS=1500` and
/// `--dart-define=MOCK_FAIL_NETWORK=true`.
///
/// The fields can also be changed at runtime, which is how tests make "the
/// next call fails, then it works".
class MockControls {
  MockControls({Duration? latency, this.failNetwork = false})
    : latency = latency ?? const Duration(milliseconds: _defaultLatencyMs);

  /// No waiting and no failures. For tests.
  MockControls.instant() : latency = Duration.zero, failNetwork = false;

  /// What the build flags ask for.
  MockControls.fromEnvironment()
    : latency = const Duration(milliseconds: _defaultLatencyMs),
      failNetwork = _envFailNetwork;

  /// How long every call takes.
  Duration latency;

  /// While true, every call fails with a network error.
  bool failNetwork;

  int _failNextCalls = 0;

  /// Makes the next [count] calls fail with a network error.
  void failNext([int count = 1]) => _failNextCalls = count;

  /// Called at the start of every repository operation. Waits for [latency],
  /// then throws a network [ApiError] when a failure is asked for.
  Future<void> simulate() async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
    if (failNetwork) throw const ApiError.network();
    if (_failNextCalls > 0) {
      _failNextCalls--;
      throw const ApiError.network();
    }
  }
}

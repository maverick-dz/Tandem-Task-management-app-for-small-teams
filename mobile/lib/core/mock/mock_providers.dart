import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tandem/core/mock/fixtures/demo_fixtures.dart';
import 'package:tandem/core/mock/mock_clock.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/mock_ids.dart';
import 'package:tandem/core/mock/mock_store.dart';

/// The time source of the mock layer. Tests override it with a manual clock.
final mockClockProvider = Provider<MockClock>((ref) => const SystemMockClock());

/// Makes ids and invite codes.
final mockIdsProvider = Provider<MockIdGenerator>((ref) => MockIdGenerator());

/// Latency and failures. Build flags: `MOCK_LATENCY_MS`, `MOCK_FAIL_NETWORK`.
final mockControlsProvider = Provider<MockControls>(
  (ref) => MockControls.fromEnvironment(),
);

/// The in-memory database, filled with the demo world when first read.
/// Nothing is saved: a cold start forgets everything. Tests that want an empty
/// store override this provider.
final mockStoreProvider = Provider<MockStore>((ref) {
  final store = MockStore(
    clock: ref.watch(mockClockProvider),
    ids: ref.watch(mockIdsProvider),
  );
  seedDemoFixtures(store);
  return store;
});

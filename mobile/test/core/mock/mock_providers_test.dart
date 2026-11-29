import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/mock/mock_clock.dart';
import 'package:tandem/core/mock/mock_providers.dart';

void main() {
  test('the store is seeded with the demo world and is shared', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final store = container.read(mockStoreProvider);
    expect(store.findUserByEmail('amina@tandem.example'), isNotNull);
    expect(container.read(mockStoreProvider), same(store));
  });

  test('every container gets its own fresh store', () {
    final a = ProviderContainer();
    final b = ProviderContainer();
    addTearDown(a.dispose);
    addTearDown(b.dispose);
    expect(a.read(mockStoreProvider), isNot(same(b.read(mockStoreProvider))));
  });

  test('the clock can be overridden and the store follows it', () {
    final clock = ManualMockClock(DateTime.utc(2026, 11, 28, 12));
    final container = ProviderContainer(
      overrides: [mockClockProvider.overrideWithValue(clock)],
    );
    addTearDown(container.dispose);
    final store = container.read(mockStoreProvider);
    final amina = store.findUserByEmail('amina@tandem.example')!;
    expect(amina.createdAt.isBefore(clock.now()), isTrue);
    expect(store.clock, same(clock));
  });

  test('the ids, controls and clock providers give usable objects', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(mockClockProvider).now().isUtc, isTrue);
    expect(container.read(mockIdsProvider).next(), isNotEmpty);
    expect(container.read(mockControlsProvider).latency, isNotNull);
  });
}

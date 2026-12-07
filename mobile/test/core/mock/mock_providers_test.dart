import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/di/app_dependencies.dart';
import 'package:tandem/core/mock/mock_clock.dart';

void main() {
  test('the store is seeded with the demo world and is shared', () {
    final deps = AppDependencies();
    addTearDown(deps.dispose);
    final store = deps.mockStore;
    expect(store.findUserByEmail('amina@tandem.example'), isNotNull);
    expect(deps.mockStore, same(store));
  });

  test('every AppDependencies gets its own fresh store', () {
    final a = AppDependencies();
    final b = AppDependencies();
    addTearDown(a.dispose);
    addTearDown(b.dispose);
    expect(a.mockStore, isNot(same(b.mockStore)));
  });

  test('the clock can be overridden and the store follows it', () {
    final clock = ManualMockClock(DateTime.utc(2026, 11, 28, 12));
    final deps = AppDependencies(mockClock: clock);
    addTearDown(deps.dispose);
    final store = deps.mockStore;
    final amina = store.findUserByEmail('amina@tandem.example')!;
    expect(amina.createdAt.isBefore(clock.now()), isTrue);
    expect(store.clock, same(clock));
  });

  test('the ids, controls and clock defaults give usable objects', () {
    final deps = AppDependencies();
    addTearDown(deps.dispose);
    expect(deps.mockClock.now().isUtc, isTrue);
    expect(deps.mockIds.next(), isNotEmpty);
    expect(deps.mockControls.latency, isNotNull);
  });
}

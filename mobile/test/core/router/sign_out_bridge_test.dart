import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/mock/fixtures/demo_fixtures.dart';
import 'package:tandem/core/mock/mock_clock.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/mock_ids.dart';
import 'package:tandem/core/mock/mock_providers.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/core/network/current_user.dart';
import 'package:tandem/core/network/session.dart';
import 'package:tandem/core/router/router_refresh.dart';
import 'package:tandem/features/auth/data/auth_repository.dart';
import 'package:tandem/features/auth/data/models/reset_status.dart';

const _email = 'amina@tandem.example';

const _amina = CurrentUser(
  id: 'u1',
  email: _email,
  fullName: 'Amina',
  language: 'en',
);

/// M's session without secure storage or push: only the state changes.
class _FakeSession extends SessionNotifier {
  @override
  Future<void> signOut() async {
    state = const SessionState(restored: true, signedIn: false);
  }

  void markSignedIn() {
    state = const SessionState(restored: true, signedIn: true);
  }
}

void main() {
  late ProviderContainer container;

  setUp(() {
    final store = MockStore(
      clock: ManualMockClock(DateTime.utc(2026, 11, 28, 12)),
      ids: MockIdGenerator(),
    );
    seedDemoFixtures(store);
    container = ProviderContainer(
      overrides: [
        mockStoreProvider.overrideWithValue(store),
        mockControlsProvider.overrideWithValue(MockControls.instant()),
        sessionProvider.overrideWith(_FakeSession.new),
      ],
    );
    addTearDown(container.dispose);
    // The router reads this at start-up and keeps it for the whole app.
    container.read(routerRefreshProvider);
  });

  test('M\'s sign-out clears R\'s signed-in person', () async {
    container.read(authStateProvider.notifier).signIn(_amina);
    expect(container.read(authStateProvider).isSignedIn, isTrue);

    await container.read(sessionProvider.notifier).signOut();

    expect(container.read(authStateProvider).isSignedIn, isFalse);
    expect(container.read(authStateProvider).user, isNull);
  });

  test('it also forgets a pending simulated reset', () async {
    final repo = container.read(authRepositoryProvider);
    await repo.requestPasswordReset(_email);
    expect(await repo.resetStatus(), ResetStatus.pending);
    container.read(authStateProvider.notifier).signIn(_amina);

    await container.read(sessionProvider.notifier).signOut();

    expect(await repo.resetStatus(), ResetStatus.none);
  });

  test(
    'the router is told so the guard can move the person to sign-in',
    () async {
      container.read(authStateProvider.notifier).signIn(_amina);
      var count = 0;
      container.read(routerRefreshProvider).addListener(() => count++);

      await container.read(sessionProvider.notifier).signOut();

      expect(count, greaterThanOrEqualTo(1));
    },
  );

  test('a session that is signed in leaves R\'s state alone', () {
    container.read(authStateProvider.notifier).signIn(_amina);

    (container.read(sessionProvider.notifier) as _FakeSession).markSignedIn();

    expect(container.read(authStateProvider).isSignedIn, isTrue);
  });

  test('a session change while nobody is signed in does nothing', () async {
    var count = 0;
    container.read(routerRefreshProvider).addListener(() => count++);

    await container.read(sessionProvider.notifier).signOut();

    expect(container.read(authStateProvider).isSignedIn, isFalse);
    expect(count, 0);
  });
}

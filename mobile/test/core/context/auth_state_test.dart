import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/network/current_user.dart';

const _amina = CurrentUser(
  id: 'u1',
  email: 'amina@tandem.example',
  fullName: 'Amina',
  language: 'en',
);

const _sara = CurrentUser(
  id: 'u2',
  email: 'sara@tandem.example',
  fullName: 'Sara',
  language: 'fr',
);

void main() {
  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
  });

  test('starts signed out', () {
    final state = container.read(authStateProvider);
    expect(state.isSignedIn, isFalse);
    expect(state.status, AuthStatus.signedOut);
    expect(state.user, isNull);
    expect(container.read(signedInUserProvider), isNull);
  });

  test('signIn stores the user and signOut clears it', () {
    final notifier = container.read(authStateProvider.notifier);

    notifier.signIn(_amina);
    expect(container.read(authStateProvider).isSignedIn, isTrue);
    expect(container.read(signedInUserProvider)?.id, 'u1');

    notifier.signOut();
    expect(container.read(authStateProvider).isSignedIn, isFalse);
    expect(container.read(signedInUserProvider), isNull);
  });

  test('signing in as another person replaces the user', () {
    final notifier = container.read(authStateProvider.notifier);
    notifier.signIn(_amina);
    notifier.signIn(_sara);
    expect(container.read(signedInUserProvider)?.fullName, 'Sara');
  });

  test('equality compares the person, not the object', () {
    const copy = CurrentUser(
      id: 'u1',
      email: 'amina@tandem.example',
      fullName: 'Amina',
      language: 'en',
    );
    expect(const AuthState.signedIn(_amina), const AuthState.signedIn(copy));
    expect(
      const AuthState.signedIn(_amina) == const AuthState.signedIn(_sara),
      isFalse,
    );
    expect(const AuthState.signedOut(), const AuthState.signedOut());
    expect(
      const AuthState.signedOut() == const AuthState.signedIn(_amina),
      isFalse,
    );
  });
}

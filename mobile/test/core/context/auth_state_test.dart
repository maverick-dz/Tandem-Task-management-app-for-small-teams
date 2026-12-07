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
  late AuthCubit cubit;

  setUp(() {
    cubit = AuthCubit();
    addTearDown(cubit.close);
  });

  test('starts signed out', () {
    final state = cubit.state;
    expect(state.isSignedIn, isFalse);
    expect(state.status, AuthStatus.signedOut);
    expect(state.user, isNull);
  });

  test('signIn stores the user and signOut clears it', () {
    cubit.signIn(_amina);
    expect(cubit.state.isSignedIn, isTrue);
    expect(cubit.state.user?.id, 'u1');

    cubit.signOut();
    expect(cubit.state.isSignedIn, isFalse);
    expect(cubit.state.user, isNull);
  });

  test('signing in as another person replaces the user', () {
    cubit.signIn(_amina);
    cubit.signIn(_sara);
    expect(cubit.state.user?.fullName, 'Sara');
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

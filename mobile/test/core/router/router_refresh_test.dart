import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/network/current_user.dart';
import 'package:tandem/core/router/router_refresh.dart';

const _user = CurrentUser(
  id: 'u1',
  email: 'amina@tandem.example',
  fullName: 'Amina',
  language: 'en',
);

void main() {
  test('the router is told when the signed-in person changes', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    var count = 0;
    container.read(routerRefreshProvider).addListener(() => count++);

    container.read(authStateProvider.notifier).signIn(_user);
    expect(count, greaterThanOrEqualTo(1));

    final afterSignIn = count;
    container.read(authStateProvider.notifier).signOut();
    expect(count, greaterThan(afterSignIn));
  });
}

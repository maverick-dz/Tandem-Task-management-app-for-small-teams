import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tandem/core/mock/fixtures/demo_users.dart';
import 'package:tandem/core/mock/mock_providers.dart';
import 'package:tandem/core/network/current_user.dart';
import 'package:tandem/core/storage/storage_providers.dart';

enum AuthStatus { signedOut, signedIn }

/// Who is signed in, as far as the prototype's screens are concerned.
///
/// There is no token here on purpose. This is independent of the network
/// layer's `sessionProvider`, which the prototype never signs in (it needs a
/// real token). Only the auth feature writes it.
class AuthState {
  const AuthState.signedOut() : status = AuthStatus.signedOut, user = null;

  const AuthState.signedIn(CurrentUser this.user)
    : status = AuthStatus.signedIn;

  final AuthStatus status;
  final CurrentUser? user;

  bool get isSignedIn => status == AuthStatus.signedIn;

  @override
  bool operator ==(Object other) {
    if (other is! AuthState || other.status != status) return false;
    final a = user;
    final b = other.user;
    if (a == null || b == null) return a == b;
    return a.id == b.id &&
        a.email == b.email &&
        a.fullName == b.fullName &&
        a.language == b.language &&
        a.consentVersion == b.consentVersion;
  }

  @override
  int get hashCode => Object.hash(status, user?.id, user?.email);
}

/// Written by the auth feature only (sign-in, sign-up, sign-out).
///
/// Signing out here does not forget a pending simulated password reset: the
/// sign-out flow must also call `AuthRepository.signOut()`.
class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    final settings = ref.read(initialSettingsProvider);
    final email = settings.signedInEmail;
    if (email == null || email.trim().isEmpty) {
      return const AuthState.signedOut();
    }
    try {
      final store = ref.read(mockStoreProvider);
      var user = store.findUserByEmail(email);
      if (user == null) {
        final fullName = settings.signedInFullName;
        if (fullName == null || fullName.trim().isEmpty) {
          return const AuthState.signedOut();
        }
        user = store.addUser(
          fullName: fullName,
          email: email,
          password: demoPassword,
        );
      }
      if (!user.isActive) return const AuthState.signedOut();
      return AuthState.signedIn(
        CurrentUser(
          id: user.id,
          email: user.email,
          fullName: user.fullName,
          language: user.language,
        ),
      );
    } on Object {
      return const AuthState.signedOut();
    }
  }

  void signIn(CurrentUser user) => state = AuthState.signedIn(user);

  void signOut() {
    state = const AuthState.signedOut();
    ref.read(settingsProvider.notifier).clearSignedInUser();
  }
}

final authStateProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);

/// The signed-in person, or null. Read-only façade for other features.
final signedInUserProvider = Provider<CurrentUser?>(
  (ref) => ref.watch(authStateProvider.select((s) => s.user)),
);

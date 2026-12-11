import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tandem/core/config/app_config.dart';
import 'package:tandem/core/database/local_database.dart';
import 'package:tandem/core/mock/fixtures/demo_users.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/core/network/current_user.dart';
import 'package:tandem/core/storage/settings_cubit.dart';

enum AuthStatus { signedOut, signedIn }

/// Who is signed in, as far as the prototype's screens are concerned.
///
/// There is no token here on purpose. This is independent of the network
/// layer's [SessionCubit], which the prototype never signs in (it needs a real
/// token). Only the auth feature writes it.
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
class AuthCubit extends Cubit<AuthState> {
  AuthCubit({SettingsCubit? settings, MockStore? store})
    : _settings = settings,
      super(_initialState(settings, store));

  final SettingsCubit? _settings;

  static AuthState _initialState(SettingsCubit? settings, MockStore? store) {
    if (settings == null) return const AuthState.signedOut();
    final initial = settings.state;
    final email = initial.signedInEmail;
    if (email == null || email.trim().isEmpty) {
      return const AuthState.signedOut();
    }

    // Real backend: restore the id saved at sign-in, so the SQLite cache
    // (keyed by account_id) is found again after a restart, even offline.
    final savedId = initial.signedInUserId;
    if (!AppConfig.useMockAuth && savedId != null && savedId.isNotEmpty) {
      return AuthState.signedIn(
        CurrentUser(
          id: savedId,
          email: email,
          fullName: initial.signedInFullName ?? '',
          language: initial.languageCode ?? 'device',
        ),
      );
    }

    // Mock mode (or old installs with no saved id): the existing lookup.
    if (store == null) return const AuthState.signedOut();
    try {
      var user = store.findUserByEmail(email);
      if (user == null) {
        final fullName = initial.signedInFullName;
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

  void signIn(CurrentUser user) {
    final previousId = state.user?.id;
    if (previousId != null && previousId != user.id) {
      unawaited(_clearLocalBestEffort(previousId));
    }
    emit(AuthState.signedIn(user));
  }

  void signOut() {
    final previousId = state.user?.id;
    emit(const AuthState.signedOut());
    if (previousId != null) {
      unawaited(_clearLocalBestEffort(previousId));
    }
    final settings = _settings;
    if (settings != null) {
      unawaited(settings.clearSignedInUser());
    }
  }

  Future<void> _clearLocalBestEffort(String accountId) async {
    try {
      await LocalDatabase.getInstance().clearAccountData(accountId);
    } on Object {
      // Bare unit tests without sqflite FFI do not have an open database.
    }
  }
}

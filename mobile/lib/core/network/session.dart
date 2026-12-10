import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tandem/core/notifications/push_registration.dart';
import 'package:tandem/core/state/subscriptions_mixin.dart';
import 'package:tandem/core/storage/token_storage.dart';

class SessionState {
  const SessionState({this.restored = false, this.signedIn = false});

  /// False until the stored token has been looked up at launch.
  final bool restored;
  final bool signedIn;

  @override
  bool operator ==(Object other) =>
      other is SessionState &&
      other.restored == restored &&
      other.signedIn == signedIn;

  @override
  int get hashCode => Object.hash(restored, signedIn);
}

/// Who is signed in. The sign-in screens (R) call [signIn] with the token the
/// API returns; the sign-out dialog (M) calls [signOut].
class SessionCubit extends Cubit<SessionState>
    with SubscriptionsMixin<SessionState> {
  SessionCubit({
    required TokenStorage tokenStorage,
    required PushRegistration pushRegistration,
    Stream<void>? unauthorizedStream,
  }) : _tokenStorage = tokenStorage,
       _pushRegistration = pushRegistration,
       super(const SessionState()) {
    if (unauthorizedStream != null) {
      track(unauthorizedStream.listen((_) => unawaited(expire())));
    }
  }

  final TokenStorage _tokenStorage;
  final PushRegistration _pushRegistration;

  Future<void> restore() async {
    final token = await _tokenStorage.read();
    if (isClosed) return;
    emit(SessionState(restored: true, signedIn: token != null));
  }

  Future<void> signIn(String token) async {
    await _tokenStorage.write(token);
    if (isClosed) return;
    emit(const SessionState(restored: true, signedIn: true));
  }

  /// The repository already stored the token. Only record that we are signed in.
  void markSignedIn() {
    if (isClosed) return;
    emit(const SessionState(restored: true, signedIn: true));
  }

  /// Unregisters the phone from push first, so the next owner of the phone gets
  /// nothing meant for you, then forgets the token.
  Future<void> signOut() async {
    try {
      await _pushRegistration.unregister();
    } on Object {
      // best effort: a failed unregister must never keep someone signed in
    }
    await expire();
  }

  /// The token is no longer valid (401) or the person signed out.
  Future<void> expire() async {
    await _tokenStorage.clear();
    if (isClosed) return;
    emit(const SessionState(restored: true, signedIn: false));
  }
}

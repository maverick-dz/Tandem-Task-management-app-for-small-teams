import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

/// Tracks stream subscriptions on a [Cubit] and cancels them on [close].
mixin SubscriptionsMixin<S> on Cubit<S> {
  final List<StreamSubscription<Object?>> _subscriptions =
      <StreamSubscription<Object?>>[];

  T track<T extends StreamSubscription<Object?>>(T subscription) {
    if (isClosed) {
      unawaited(subscription.cancel());
      return subscription;
    }
    _subscriptions.add(subscription);
    return subscription;
  }

  @override
  Future<void> close() async {
    final subscriptions = List<StreamSubscription<Object?>>.of(_subscriptions);
    _subscriptions.clear();
    await Future.wait<void>(subscriptions.map((s) => s.cancel()));
    return super.close();
  }
}

import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tandem/core/state/subscriptions_mixin.dart';

bool _online(List<ConnectivityResult> results) =>
    results.any((r) => r != ConnectivityResult.none);

/// True while the phone has a connection. Version 1 reads from the last loaded
/// data when this is false and needs a connection to edit (spec 5.1).
class ConnectivityCubit extends Cubit<bool> with SubscriptionsMixin<bool> {
  ConnectivityCubit({
    Stream<bool>? stream,
    Connectivity? connectivity,
    bool initialOnline = true,
  }) : _connectivity = connectivity ?? (stream == null ? Connectivity() : null),
       super(initialOnline) {
    if (stream != null) {
      track(
        stream.listen((online) {
          if (!isClosed) emit(online);
        }),
      );
    } else {
      unawaited(_init());
    }
  }

  final Connectivity? _connectivity;

  Future<void> _init() async {
    final c = _connectivity!;
    try {
      final current = _online(await c.checkConnectivity());
      if (isClosed) return;
      emit(current);
      track(
        c.onConnectivityChanged.map(_online).listen((online) {
          if (!isClosed) emit(online);
        }, onError: (_) {}),
      );
    } on Object {
      // Keep the initial online state when connectivity is unavailable.
    }
  }
}

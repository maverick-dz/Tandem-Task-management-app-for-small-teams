import 'dart:async';

/// Broadcasts 401 unauthorized events from the HTTP layer to the session cubit.
class UnauthorizedSignal {
  final StreamController<void> _controller = StreamController<void>.broadcast();

  Stream<void> get stream => _controller.stream;

  void emit() {
    if (!_controller.isClosed) _controller.add(null);
  }

  Future<void> dispose() => _controller.close();
}

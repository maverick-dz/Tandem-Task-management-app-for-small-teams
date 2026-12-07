import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/network/unauthorized_signal.dart';
import 'package:tandem/core/state/load_cubit.dart';
import 'package:tandem/core/state/load_state.dart';

class _TestLoadCubit extends LoadCubit<int> {
  _TestLoadCubit(this._fetcher);

  final Future<int> Function() _fetcher;
  int reloadedCount = 0;

  @override
  Future<int> fetch() => _fetcher();

  @override
  void onDataReloaded(int data) {
    reloadedCount++;
  }
}

void main() {
  test('LoadState preserves previous value across loading and failure', () {
    const initial = LoadState<int>.loading();
    expect(initial.isLoading, isTrue);
    expect(initial.hasValue, isFalse);
    expect(initial.value, isNull);

    const data = LoadState<int>.data(42);
    expect(data.hasValue, isTrue);
    expect(data.value, 42);
    expect(
      data.when(data: (v) => 'd:$v', loading: () => 'l', error: (e) => 'e:$e'),
      'd:42',
    );

    final reloading = LoadState<int>.loading(
      previous: data.value,
      hasPrevious: data.hasValue,
    );
    expect(reloading.isLoading, isTrue);
    expect(reloading.hasValue, isTrue);
    expect(reloading.value, 42);

    final failed = LoadState<int>.failure(
      'boom',
      previous: data.value,
      hasPrevious: data.hasValue,
    );
    expect(failed.hasError, isTrue);
    expect(failed.error, 'boom');
    expect(failed.hasValue, isTrue);
    expect(failed.value, 42);
    expect(
      failed.when(
        data: (v) => 'd:$v',
        loading: () => 'l',
        error: (e) => 'e:$e',
      ),
      'e:boom',
    );
  });

  test('LoadCubit drops stale ticket when reload supersedes load', () async {
    final first = Completer<int>();
    final second = Completer<int>();
    var calls = 0;
    final cubit = _TestLoadCubit(() {
      calls++;
      return calls == 1 ? first.future : second.future;
    });
    addTearDown(cubit.close);

    final loadFuture = cubit.load();
    final reloadFuture = cubit.reload();

    second.complete(2);
    await reloadFuture;
    expect(cubit.state.value, 2);
    expect(cubit.reloadedCount, 1);

    first.complete(1);
    await loadFuture;
    expect(cubit.state.value, 2);
  });

  test('LoadCubit restart drops previous value and increments epoch', () async {
    var value = 1;
    final cubit = _TestLoadCubit(() async => value);
    addTearDown(cubit.close);

    await cubit.load();
    expect(cubit.state.value, 1);

    value = 9;
    final future = cubit.restart();
    expect(cubit.state.isLoading, isTrue);
    expect(cubit.state.hasValue, isFalse);
    await future;
    expect(cubit.state.value, 9);
  });

  test('SubscriptionsMixin cancels tracked streams on close', () async {
    final signal = UnauthorizedSignal();
    addTearDown(signal.dispose);

    var events = 0;
    final cubit = _TestLoadCubit(() async => 1);
    cubit.track(signal.stream.listen((_) => events++));

    signal.emit();
    await Future<void>.delayed(Duration.zero);
    expect(events, 1);

    await cubit.close();
    signal.emit();
    await Future<void>.delayed(Duration.zero);
    expect(events, 1);
  });
}

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tandem/core/state/load_state.dart';
import 'package:tandem/core/state/subscriptions_mixin.dart';

/// Base [Cubit] for async resources with epoch + ticket staleness checks.
abstract class LoadCubit<T> extends Cubit<LoadState<T>>
    with SubscriptionsMixin<LoadState<T>> {
  LoadCubit([LoadState<T>? initial]) : super(initial ?? LoadLoading<T>());

  int _epoch = 0;
  int _ticket = 0;

  int get epoch => _epoch;

  @protected
  Future<T> fetch();

  @protected
  void onDataLoaded(T data) {}

  @protected
  void onDataReloaded(T data) {}

  @protected
  bool isStale(int epoch, [int? ticket]) =>
      isClosed || epoch != _epoch || (ticket != null && ticket != _ticket);

  Future<void> load() async {
    if (isClosed) return;
    final epoch = _epoch;
    final ticket = ++_ticket;
    emit(
      LoadState<T>.loading(previous: state.value, hasPrevious: state.hasValue),
    );
    try {
      final data = await fetch();
      if (isStale(epoch, ticket)) return;
      emit(LoadState<T>.data(data));
      onDataLoaded(data);
    } on Object catch (error) {
      if (isStale(epoch, ticket)) return;
      emit(
        LoadState<T>.failure(
          error,
          previous: state.value,
          hasPrevious: state.hasValue,
        ),
      );
    }
  }

  /// Clears previous data, increments [epoch] and reloads from scratch.
  Future<void> restart() async {
    if (isClosed) return;
    _epoch++;
    final epoch = _epoch;
    final ticket = ++_ticket;
    emit(LoadLoading<T>());
    try {
      final data = await fetch();
      if (isStale(epoch, ticket)) return;
      emit(LoadState<T>.data(data));
      onDataLoaded(data);
    } on Object catch (error) {
      if (isStale(epoch, ticket)) return;
      emit(LoadState<T>.failure(error));
    }
  }

  /// Quietly refreshes without emitting loading; throws on failure.
  Future<T> reload() async {
    final epoch = _epoch;
    final ticket = ++_ticket;
    final data = await fetch();
    if (isStale(epoch, ticket)) return data;
    emit(LoadState<T>.data(data));
    onDataReloaded(data);
    return data;
  }

  Future<void> reloadQuietly() async {
    try {
      await reload();
    } on Object {
      // Keep the existing state when a follow-up refresh fails.
    }
  }
}

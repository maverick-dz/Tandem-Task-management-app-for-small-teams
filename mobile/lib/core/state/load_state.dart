/// Async resource state keeping the previous value across loading and failure.
sealed class LoadState<T> {
  const LoadState();

  const factory LoadState.loading({T? previous, bool hasPrevious}) =
      LoadLoading<T>;

  const factory LoadState.data(T value) = LoadData<T>;

  const factory LoadState.failure(
    Object error, {
    T? previous,
    bool hasPrevious,
  }) = LoadFailure<T>;

  T? get value;
  bool get hasValue;
  bool get isLoading;
  bool get hasError;
  Object? get error;

  R when<R>({
    required R Function(T data) data,
    required R Function() loading,
    required R Function(Object error) error,
    bool skipLoadingOnReload = false,
    bool skipError = false,
  }) {
    switch (this) {
      case LoadData<T>(:final value):
        return data(value);
      case LoadLoading<T>():
        if (skipLoadingOnReload && hasValue) {
          return data(value as T);
        }
        return loading();
      case LoadFailure<T>(error: final err):
        if (skipError && hasValue) {
          return data(value as T);
        }
        return error(err);
    }
  }
}

final class LoadLoading<T> extends LoadState<T> {
  const LoadLoading({this.previous, this.hasPrevious = false});

  final T? previous;
  final bool hasPrevious;

  @override
  T? get value => previous;

  @override
  bool get hasValue => hasPrevious || previous != null;

  @override
  bool get isLoading => true;

  @override
  bool get hasError => false;

  @override
  Object? get error => null;

  @override
  bool operator ==(Object other) =>
      other is LoadLoading<T> &&
      other.previous == previous &&
      other.hasValue == hasValue;

  @override
  int get hashCode => Object.hash(LoadLoading, previous, hasValue);
}

final class LoadData<T> extends LoadState<T> {
  const LoadData(this.value);

  @override
  final T value;

  @override
  bool get hasValue => true;

  @override
  bool get isLoading => false;

  @override
  bool get hasError => false;

  @override
  Object? get error => null;

  @override
  bool operator ==(Object other) =>
      other is LoadData<T> && other.value == value;

  @override
  int get hashCode => Object.hash(LoadData, value);
}

final class LoadFailure<T> extends LoadState<T> {
  const LoadFailure(this.error, {this.previous, this.hasPrevious = false});

  @override
  final Object error;
  final T? previous;
  final bool hasPrevious;

  @override
  T? get value => previous;

  @override
  bool get hasValue => hasPrevious || previous != null;

  @override
  bool get isLoading => false;

  @override
  bool get hasError => true;

  @override
  bool operator ==(Object other) =>
      other is LoadFailure<T> &&
      other.error == error &&
      other.previous == previous &&
      other.hasValue == hasValue;

  @override
  int get hashCode => Object.hash(LoadFailure, error, previous, hasValue);
}

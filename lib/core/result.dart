sealed class Result<T, E extends AppFailure> {
  const Result();
}

final class Ok<T, E extends AppFailure> extends Result<T, E> {
  const Ok(this.value);

  final T value;
}

final class Err<T, E extends AppFailure> extends Result<T, E> {
  const Err(this.failure);

  final E failure;
}

sealed class AppFailure {
  const AppFailure(this.message);

  final String message;
}

final class UnexpectedFailure extends AppFailure {
  const UnexpectedFailure(super.message);
}

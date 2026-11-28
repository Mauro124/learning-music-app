/// Resultado genérico tipado con Dart 3 sealed classes.
sealed class Result<T> {
  const Result();
}

final class Success<T> extends Result<T> {
  const Success(this.data);

  final T data;
}

final class Failure<T> extends Result<T> {
  const Failure(this.message, [this.cause]);

  final String message;
  final Object? cause;
}

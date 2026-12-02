import 'package:tred_mobile_api_suite/util/result/api_exception.dart';

sealed class ApiResult<T> {
  const ApiResult();

  R when<R>({
    required R Function(T data) onSuccess,
    required R Function(ApiException exception) onFailure,
  }) =>
      switch (this) {
        Success<T>(:final data) => onSuccess(data),
        Failure<T>(:final exception) => onFailure(exception),
      };

  T getOrThrow() => switch (this) {
        Success<T>(:final data) => data,
        Failure<T>(:final exception) => throw exception,
      };

  T? getOrNull() => switch (this) {
        Success<T>(:final data) => data,
        Failure<T>() => null,
      };

  bool get isSuccess => this is Success<T>;
  bool get isFailure => this is Failure<T>;
}

final class Success<T> extends ApiResult<T> {
  const Success(this.data);
  final T data;
}

final class Failure<T> extends ApiResult<T> {
  const Failure(this.exception);
  final ApiException exception;
}

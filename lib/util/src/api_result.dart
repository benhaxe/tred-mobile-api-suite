import 'package:tred_mobile_api_suite/util/src/api_exception.dart';

sealed class ApiResult<T> {
  const ApiResult();

  R when<R>({
    required R Function(T data) onSuccess,
    required R Function(ApiException exception) onFailure,
  }) =>
      switch (this) {
        ApiSuccess<T>(:final data) => onSuccess(data),
        ApiFailure<T>(:final exception) => onFailure(exception),
      };

  T getOrThrow() => switch (this) {
        ApiSuccess<T>(:final data) => data,
        ApiFailure<T>(:final exception) => throw exception,
      };

  T? getOrNull() => switch (this) {
        ApiSuccess<T>(:final data) => data,
        ApiFailure<T>() => null,
      };

  bool get isSuccess => this is ApiSuccess<T>;
  bool get isFailure => this is ApiFailure<T>;
}

final class ApiSuccess<T> extends ApiResult<T> {
  const ApiSuccess(this.data);
  final T data;
}

final class ApiFailure<T> extends ApiResult<T> {
  const ApiFailure(this.exception);
  final ApiException exception;
}

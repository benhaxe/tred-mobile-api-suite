import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:graphql_infra_tool/config/src/gql_exception_parser.dart';
import 'package:graphql_infra_tool/exceptions/src/gql_error_model.dart';
import 'package:tred_mobile_api_suite/tred_mobile_api_suite.dart';

sealed class GQLException extends ApiException {
  const GQLException({required super.message, super.statusCode, super.cause});

  factory GQLException.fromException(
    dynamic exception, {
    List<GQLExceptionParser>? exceptionParsers,
  }) {
    if (exceptionParsers != null) {
      for (final parser in exceptionParsers) {
        final result = parser.parse(exception);
        if (result != null) return result;
      }
    }

    if (exception is Exception) {
      if (exception is OperationException) {
        if (exception.graphqlErrors.isNotEmpty) {
          final graphqlError = exception.graphqlErrors[0];
          final errorMessage = graphqlError.message;
          final errorCode = graphqlError.extensions?['code'] ?? 'NO_CODE';
          final extensions = graphqlError.extensions;

          return AppError(
            GQLErrorModel(
              message: errorMessage,
              code: errorCode,
              extensions: extensions,
            ),
          );
        }
        return AppError(GQLErrorModel(message: 'Unknown GraphQL error'));
      } else if (exception is GQLException) {
        return exception;
      } else {
        return const UnExpectedError();
      }
    } else {
      if (exception is String && exception.contains('is not a subtype of')) {
        return const UnableToProcessError();
      }
      return const UnExpectedError();
    }
  }
}

class UnableToProcessError extends GQLException {
  const UnableToProcessError() : super(message: 'Unable to Process Data');
}

class UnExpectedError extends GQLException {
  const UnExpectedError() : super(message: 'Unexpected Error occurred');
}

class AppError extends GQLException {
  AppError(this.errorModel)
      : super(message: errorModel.message ?? 'GraphQL error');
  final GQLErrorModel errorModel;

}

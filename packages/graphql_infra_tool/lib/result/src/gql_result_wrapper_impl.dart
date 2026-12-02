import 'dart:developer';

import 'package:graphql_infra_tool/exceptions/src/gql_exceptions.dart';
import 'package:graphql_infra_tool/result/src/gql_result_wrapper.dart';
import 'package:tred_mobile_api_suite/tred_mobile_api_suite.dart';

class GQLResultWrapperSample implements GQLResultWrapperInterface {
  static final GQLResultWrapperSample _instance =
      GQLResultWrapperSample._internal();
  GQLResultWrapperSample._internal();
  factory GQLResultWrapperSample() => _instance;

  static Future<ApiResult<T>> wrap<T>(Future<T> Function() func) async {
    return _instance.call(func);
  }

  @override
  Future<ApiResult<T>> call<T>(Future<T> Function() func) async {
    try {
      final result = await func();
      return Success(result);
    } on GQLException catch (exception, stackTrace) {
      return onGQLError(exception, stackTrace);
    } catch (exception) {
      return onGQLError(
        GQLException.fromException(exception),
        StackTrace.current,
      );
    }
  }

  @override
  ApiResult<T> onGQLError<T>(GQLException exception, StackTrace stackTrace) {
    logException(exception, stackTrace);
    return Failure(exception);
  }

  void logException(GQLException exception, StackTrace stackTrace) {
    assert(() {
      log('🔥 EXCEPTION CAUGHT:');
      log('Type: ${exception.runtimeType}');
      log('Message: ${exception.message}');
      log('🔥 STACK TRACE:');
      log('$stackTrace');
      log('🔥 END DEBUG INFO');
      return true;
    }());
  }
}

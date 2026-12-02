import 'package:graphql_infra_tool/exceptions/src/gql_exceptions.dart';
import 'package:tred_mobile_api_suite/tred_mobile_api_suite.dart';

abstract class GQLResultWrapperInterface {
  Future<ApiResult<T>> call<T>(Future<T> Function() func);
  ApiResult<T> onGQLError<T>(GQLException exception, StackTrace stackTrace);
}

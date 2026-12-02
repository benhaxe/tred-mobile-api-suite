import 'package:tred_mobile_api_suite/tred_mobile_api_suite.dart';

class RestException extends ApiException {
  const RestException({
    required super.message,
    super.statusCode,
    super.cause,
  });

  factory RestException.fromResponse(int statusCode, String body) =>
      RestException(message: body, statusCode: statusCode);

  factory RestException.fromException(Object exception) =>
      RestException(message: exception.toString(), cause: exception);
}

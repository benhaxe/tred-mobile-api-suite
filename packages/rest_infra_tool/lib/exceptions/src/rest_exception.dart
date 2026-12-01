class RestException implements Exception {
  const RestException({
    required this.message,
    this.statusCode,
    this.cause,
  });

  factory RestException.fromResponse(int statusCode, String body) =>
      RestException(message: body, statusCode: statusCode);

  factory RestException.fromException(Object exception) =>
      RestException(message: exception.toString(), cause: exception);

  final String message;
  final int? statusCode;
  final Object? cause;

  @override
  String toString() => 'RestException($statusCode): $message';
}

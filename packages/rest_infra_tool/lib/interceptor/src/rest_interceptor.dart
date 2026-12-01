import 'package:http/http.dart' as http;

abstract class RestInterceptor {
  Future<http.Request> onRequest(http.Request request) async => request;
  Future<http.Response> onResponse(http.Response response) async => response;
  Future<Exception> onError(Exception error) async => error;
}

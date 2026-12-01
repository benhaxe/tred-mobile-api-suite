import 'package:rest_infra_tool/interceptor/interceptor.dart';

class RestConfig {
  const RestConfig({
    required this.baseUrl,
    this.defaultHeaders,
    this.interceptors,
    this.timeout = const Duration(seconds: 30),
  });

  final String baseUrl;
  final Map<String, String>? defaultHeaders;
  final List<RestInterceptor>? interceptors;
  final Duration timeout;
}

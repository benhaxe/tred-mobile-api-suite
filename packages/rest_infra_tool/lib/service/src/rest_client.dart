import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:rest_infra_tool/config/config.dart';
import 'package:rest_infra_tool/exceptions/exceptions.dart';

class RestClient {
  RestClient(this._config) : _httpClient = http.Client();

  final RestConfig _config;
  final http.Client _httpClient;

  Future<T> get<T>({
    required String path,
    required T Function(dynamic json) fromJson,
    Map<String, String>? headers,
    Map<String, String>? queryParameters,
  }) =>
      _execute('GET', path, fromJson: fromJson, headers: headers, queryParameters: queryParameters);

  Future<T> post<T>({
    required String path,
    required T Function(dynamic json) fromJson,
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) =>
      _execute('POST', path, fromJson: fromJson, body: body, headers: headers);

  Future<T> put<T>({
    required String path,
    required T Function(dynamic json) fromJson,
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) =>
      _execute('PUT', path, fromJson: fromJson, body: body, headers: headers);

  Future<T> delete<T>({
    required String path,
    required T Function(dynamic json) fromJson,
    Map<String, String>? headers,
  }) =>
      _execute('DELETE', path, fromJson: fromJson, headers: headers);

  Future<T> _execute<T>(
    String method,
    String path, {
    required T Function(dynamic json) fromJson,
    Map<String, dynamic>? body,
    Map<String, String>? headers,
    Map<String, String>? queryParameters,
  }) async {
    try {
      final uri = _buildUri(path, queryParameters);
      var request = http.Request(method, uri)
        ..headers.addAll(_mergedHeaders(headers));
      if (body != null) request.body = jsonEncode(body);

      request = await _applyRequestInterceptors(request);
      final streamed = await _httpClient.send(request).timeout(_config.timeout);
      var response = await http.Response.fromStream(streamed);
      response = await _applyResponseInterceptors(response);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return fromJson(jsonDecode(response.body));
      }
      throw RestException.fromResponse(response.statusCode, response.body);
    } on RestException {
      rethrow;
    } catch (e) {
      throw RestException.fromException(e);
    }
  }

  Uri _buildUri(String path, Map<String, String>? queryParameters) {
    final base = Uri.parse(_config.baseUrl);
    return base.replace(
      path: '${base.path}$path',
      queryParameters: queryParameters,
    );
  }

  Map<String, String> _mergedHeaders(Map<String, String>? extra) => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        ...?_config.defaultHeaders,
        ...?extra,
      };

  Future<http.Request> _applyRequestInterceptors(http.Request request) async {
    var req = request;
    for (final i in _config.interceptors ?? []) {
      req = await i.onRequest(req);
    }
    return req;
  }

  Future<http.Response> _applyResponseInterceptors(http.Response response) async {
    var res = response;
    for (final i in _config.interceptors ?? []) {
      res = await i.onResponse(res);
    }
    return res;
  }

  void dispose() => _httpClient.close();
}

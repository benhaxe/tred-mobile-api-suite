import 'package:supabase_flutter/supabase_flutter.dart';

typedef FilterCallback<T> = PostgrestFilterBuilder<T> Function(PostgrestFilterBuilder<T> q);
typedef TransformCallback = PostgrestTransformBuilder Function(PostgrestTransformBuilder q);
typedef StreamBuilderCallback = SupabaseStreamBuilder Function(SupabaseStreamFilterBuilder q);

class AppDatabaseService {
  AppDatabaseService({required SupabaseClient client}) : _client = client;

  final SupabaseClient _client;

  Future insert(
    String table, {
    required Object values,
    FilterCallback? filter,
    TransformCallback? transform,
  }) async {
    PostgrestFilterBuilder request = _client.from(table).insert(values);
    if (filter != null) request = filter(request);
    return transform == null ? await request : await transform(request);
  }

  Future<List<Map<String, dynamic>>> select(
    String table, {
    String columns = '*',
    FilterCallback? filter,
    TransformCallback? transform,
  }) async {
    PostgrestFilterBuilder request = _client.from(table).select(columns);
    if (filter != null) request = filter(request);
    return transform == null ? await request : await transform(request);
  }

  Future<(int count, List<Map<String, dynamic>> data)> countSelection(
    String table, {
    String columns = '*',
    FilterCallback? filter,
    TransformCallback? transform,
  }) async {
    PostgrestFilterBuilder request = _client.from(table).select(columns);
    if (filter != null) request = filter(request);
    final response = transform == null
        ? await request.count(CountOption.exact)
        : await transform(request).count(CountOption.exact);
    return (response.count, response.data as List<Map<String, dynamic>>);
  }

  Future<Map<String, dynamic>> selectSingle(
    String table, {
    String columns = '*',
    FilterCallback? filter,
    TransformCallback? transform,
  }) async {
    PostgrestFilterBuilder request = _client.from(table).select(columns);
    if (filter != null) request = filter(request);
    return transform == null ? await request.single() : await transform(request);
  }

  Future upsert(
    String table, {
    required Object values,
    FilterCallback? filter,
    TransformCallback? transform,
  }) async {
    PostgrestFilterBuilder request = _client.from(table).upsert(values);
    if (filter != null) request = filter(request);
    return transform == null ? await request : await transform(request);
  }

  Future update(
    String table, {
    required Map values,
    FilterCallback? filter,
    TransformCallback? transform,
  }) async {
    PostgrestFilterBuilder request = _client.from(table).update(values);
    if (filter != null) request = filter(request);
    return transform == null ? await request : await transform(request);
  }

  Future delete(
    String table, {
    FilterCallback? filter,
    TransformCallback? transform,
  }) async {
    PostgrestFilterBuilder request = _client.from(table).delete();
    if (filter != null) request = filter(request);
    return transform == null ? await request : await transform(request);
  }

  Future rpc(
    String function, {
    Map<String, dynamic>? params,
    FilterCallback? filter,
    TransformCallback? transform,
  }) async {
    PostgrestFilterBuilder request = _client.rpc(function, params: params);
    if (filter != null) request = filter(request);
    return transform == null ? await request : await transform(request);
  }

  Stream<List<Map<String, dynamic>>> stream(
    String table, {
    required List<String> primaryKey,
    StreamBuilderCallback? builderCallback,
  }) {
    final builder = _client.from(table).stream(primaryKey: primaryKey);
    return builderCallback != null ? builderCallback(builder) : builder;
  }
}

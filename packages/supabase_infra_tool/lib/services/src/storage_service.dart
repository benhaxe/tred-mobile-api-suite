import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

class AppStorageService {
  AppStorageService({required SupabaseClient client}) : _client = client;

  final SupabaseClient _client;

  Future<String> uploadFile(
    String filePath, {
    required String bucket,
    int? retryAttempts,
  }) async {
    final refId = DateTime.now().millisecondsSinceEpoch;
    final file = File(filePath);
    final filename = filePath.split('/').last;
    final path = '$filename-$refId'.trim().replaceAll('..', '').replaceAll('~', '');

    await _client.storage.from(bucket).upload(path, file, retryAttempts: retryAttempts);

    return '${_client.storage.url}/object/public/$bucket/$path';
  }

  Future<void> deleteFiles(List<String> urls, {required String bucket}) async {
    final leading = '${_client.storage.url}/object/public/$bucket/';
    final paths = urls.map((url) => url.replaceAll(leading, '')).toList();
    await _client.storage.from(bucket).remove(paths);
  }
}

import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseApi {
  SupabaseClient get client => Supabase.instance.client;

  static Future<void> initialize({
    required String url,
    required String publishableKey,
  }) async {
    await Supabase.initialize(url: url, publishableKey: publishableKey);
  }
}

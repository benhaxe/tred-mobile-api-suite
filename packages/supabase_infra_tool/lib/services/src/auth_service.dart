import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseAuthService {
  SupabaseAuthService({required SupabaseClient client}) : _client = client;

  final SupabaseClient _client;

  Stream<AuthState> get changes => _client.auth.onAuthStateChange;

  User? get currentUser => _client.auth.currentUser;

  Future<void> signUp({
    required String email,
    required String password,
    Map<String, dynamic>? data,
  }) async {
    await _client.auth.signUp(email: email, password: password, data: data);
  }

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    await _client.auth.signInWithPassword(email: email, password: password);
  }

  Future<void> signInWithOtp(String email) async {
    await _client.auth.signInWithOtp(email: email, shouldCreateUser: false);
  }

  Future<void> verifyOtp(String email, String otp) async {
    await _client.auth.verifyOTP(token: otp, type: OtpType.magiclink, email: email);
  }

  Future<void> updateUser({String? newPassword, Object? data}) async {
    await _client.auth.updateUser(UserAttributes(password: newPassword, data: data));
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }
}

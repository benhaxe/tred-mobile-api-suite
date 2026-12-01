import 'package:firebase_auth/firebase_auth.dart';

class AppAuthService {
  AppAuthService({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  Stream<User?> get onAuthStateChanged => _auth.authStateChanges();

  Future<User?> getCurrentUser() async => _auth.currentUser;

  Future<User> loginWithEmail({
    required String email,
    required String password,
  }) async {
    final result = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    return result.user!;
  }

  Future<User> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    final result = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    return result.user!;
  }

  Future<bool> updatePassword({required String password}) async {
    await _auth.currentUser!.updatePassword(password);
    return true;
  }

  Future<bool> resetPassword({required String email}) async {
    await _auth.sendPasswordResetEmail(email: email);
    return true;
  }

  Future<void> signOut() async => _auth.signOut();
}

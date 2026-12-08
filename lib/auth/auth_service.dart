import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../notifications/notification_service.dart';

class AuthService {
  static final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

  static final Future<void> _googleInitialization = _googleSignIn.initialize();

  Future<UserCredential> signInWithGoogle() async {
    await _googleInitialization;

    final googleUser = await _googleSignIn.authenticate();
    final googleAuth = googleUser.authentication;

    final credential = GoogleAuthProvider.credential(
      idToken: googleAuth.idToken,
    );

    return _auth.signInWithCredential(credential);
  }

  final FirebaseAuth _auth = FirebaseAuth.instance;
  late final Stream<User?> authState = _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<UserCredential> register({
    required String email,
    required String password,
  }) {
    return _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) {
    return _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> signOut() async {
    if (NotificationService.isSigningOut ||
        NotificationService.isUpdatingPreferences) {
      throw StateError('A notification operation is in progress.');
    }

    NotificationService.isSigningOut = true;

    try {
      final notificationService = NotificationService();

      if (_auth.currentUser != null) {
        await notificationService.unsubscribeFromWellnessUpdates();

        await notificationService.invalidateDeviceToken();

        await notificationService.unregisterDevice();
      }

      await _googleInitialization;
      await _googleSignIn.signOut();
      await _auth.signOut();
    } finally {
      NotificationService.isSigningOut = false;
    }
  }

  Future<void> resetPassword(String email) {
    return _auth.sendPasswordResetEmail(email: email.trim());
  }
}

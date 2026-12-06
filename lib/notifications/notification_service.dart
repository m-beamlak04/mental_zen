import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class NotificationService {
  static bool isSigningOut = false;
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  DocumentReference<Map<String, dynamic>> _deviceDocument() {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('User is not authenticated.');
    }

    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('notificationDevices')
        .doc('current');
  }

  Future<bool> requestPermission() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    return settings.authorizationStatus == AuthorizationStatus.authorized;
  }

  Future<bool> hasPermission() async {
    final settings = await _messaging.getNotificationSettings();

    return settings.authorizationStatus == AuthorizationStatus.authorized;
  }

  Future<String?> getDeviceToken() async {
    if (!await hasPermission()) {
      return null;
    }

    return await _messaging.getToken();
  }

  Future<bool> registerDevice() async {
    if (isSigningOut) return false;

    final document = _deviceDocument();
    final token = await getDeviceToken();

    if (token == null || token.isEmpty) {
      return false;
    }

    if (isSigningOut || _auth.currentUser?.uid != document.parent.parent?.id) {
      return false;
    }

    await document.set({
      'token': token,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return true;
  }

  Future<void> unregisterDevice() async {
    final document = _deviceDocument();

    await document.delete();
  }

  Future<void> invalidateDeviceToken() async {
    await _messaging.deleteToken();
  }

  Future<void> syncDeviceRegistration() async {
    if (isSigningOut) return;

    final user = _auth.currentUser;

    if (user == null) return;

    final snapshot = await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('preferences')
        .doc('notifications')
        .get(const GetOptions(source: Source.server));

    if (isSigningOut || _auth.currentUser?.uid != user.uid) {
      return;
    }

    final enabled = snapshot.data()?['enabled'] == true;

    if (!enabled) return;

    if (!await hasPermission()) return;

    if (isSigningOut || _auth.currentUser?.uid != user.uid) {
      return;
    }

    await registerDevice();
  }

  Stream<String> get onTokenRefresh => _messaging.onTokenRefresh;
}

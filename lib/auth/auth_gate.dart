import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'dart:async';

import 'auth_service.dart';
import 'login_screen.dart';
import '../profile/profile_gate.dart';
import '../notifications/notification_service.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final AuthService _auth = AuthService();
  final NotificationService _notificationService = NotificationService();

  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<String>? _tokenSubscription;

  @override
  void initState() {
    super.initState();

    _authSubscription = _auth.authState.listen((user) {
      if (user != null) {
        _syncNotifications();
      }
    });

    _tokenSubscription = _notificationService.onTokenRefresh.listen((token) {
      _syncNotifications();
    });
  }

  Future<void> _syncNotifications() async {
    try {
      await _notificationService.syncDeviceRegistration();
    } catch (e) {
      debugPrint('Notification registration failed.');
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _tokenSubscription?.cancel();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _auth.authState,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Scaffold(
            body: Center(
              child: Text('Cannot read sign-in state. Restart and retry.'),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.data == null) {
          return const LoginScreen();
        }

        return ProfileGate(
          key: ValueKey(snapshot.data!.uid),
          user: snapshot.data!,
        );
      },
    );
  }
}

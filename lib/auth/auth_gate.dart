import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'dart:async';

import 'auth_service.dart';
import 'login_screen.dart';
import '../profile/profile_gate.dart';
import '../notifications/notification_service.dart';

import 'package:firebase_messaging/firebase_messaging.dart';

import '../main.dart';
import '../notifications/notification_navigation.dart';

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
  StreamSubscription<RemoteMessage>? _messageSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;

  @override
  void initState() {
    super.initState();

    _authSubscription = _auth.authState.listen((user) {
      if (user != null) {
        _syncNotifications();
      } else {
        NotificationNavigation.clear();
        scaffoldMessengerKey.currentState?.clearSnackBars();
      }
    });

    _tokenSubscription = _notificationService.onTokenRefresh.listen((token) {
      _syncNotifications();
    });

    _messageSubscription = _notificationService.onForegroundMessage.listen(
      _handleForegroundMessage,
    );

    _openedSubscription = _notificationService.onNotificationOpened.listen(
      _handleNotificationTap,
    );

    _checkInitialNotification();
  }

  Future<void> _checkInitialNotification() async {
    try {
      final message = await _notificationService.getInitialMessage();

      if (!mounted || message == null) return;

      _handleNotificationTap(message);
    } catch (e) {
      debugPrint('Unable to read initial notification.');
    }
  }

  void _handleNotificationTap(RemoteMessage message) {
    final user = FirebaseAuth.instance.currentUser;

    if (!mounted || user == null || NotificationService.isSigningOut) {
      return;
    }

    NotificationNavigation.request(message.data['type']?.toString(), user.uid);
  }

  void _handleForegroundMessage(RemoteMessage message) {
    final user = FirebaseAuth.instance.currentUser;

    if (!mounted || user == null || NotificationService.isSigningOut) {
      return;
    }

    final notification = message.notification;

    if (notification == null) return;

    final messenger = scaffoldMessengerKey.currentState;

    if (messenger == null) return;

    final type = message.data['type'];
    final canNavigate = type == 'mood' || type == 'journal';

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          '${notification.title ?? 'Reminder'}\n'
          '${notification.body ?? ''}',
        ),
        duration: const Duration(seconds: 6),
        action: SnackBarAction(
          label: canNavigate ? 'Open' : 'Dismiss',
          onPressed: () {
            messenger.hideCurrentSnackBar();

            if (canNavigate &&
                FirebaseAuth.instance.currentUser?.uid == user.uid) {
              _handleNotificationTap(message);
            }
          },
        ),
      ),
    );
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
    _messageSubscription?.cancel();
    _openedSubscription?.cancel();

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

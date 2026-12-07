import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/reminder.dart';
import '../models/notification_preferences.dart';

import 'package:flutter_timezone/flutter_timezone.dart';

import '../models/reminder_delivery.dart';

class ReminderService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> _remindersCollection() {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('User is not authenticated.');
    }

    return _firestore.collection('users').doc(user.uid).collection('reminders');
  }

  DocumentReference<Map<String, dynamic>> _preferencesDocument() {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('User is not authenticated.');
    }

    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('preferences')
        .doc('notifications');
  }

  Stream<NotificationPreferences> watchNotificationPreferences() {
    return _preferencesDocument()
        .snapshots(includeMetadataChanges: true)
        .where((snapshot) => !snapshot.metadata.hasPendingWrites)
        .map((snapshot) {
          final data = snapshot.data();

          if (!snapshot.exists || data == null) {
            return const NotificationPreferences();
          }

          return NotificationPreferences.fromFirestore(data);
        });
  }

  Future<void> saveNotificationPreferences(
    NotificationPreferences preferences,
  ) async {
    if (preferences.quietStartHour < 0 ||
        preferences.quietStartHour > 23 ||
        preferences.quietEndHour < 0 ||
        preferences.quietEndHour > 23) {
      throw ArgumentError('Invalid quiet hours.');
    }

    if (preferences.quietStartMinute < 0 ||
        preferences.quietStartMinute > 59 ||
        preferences.quietEndMinute < 0 ||
        preferences.quietEndMinute > 59) {
      throw ArgumentError('Invalid quiet hours minutes.');
    }

    if (preferences.dailyLimit < 1 || preferences.dailyLimit > 2) {
      throw ArgumentError('Daily reminder limit must be 1 or 2.');
    }

    final startMinutes =
        preferences.quietStartHour * 60 + preferences.quietStartMinute;

    final endMinutes =
        preferences.quietEndHour * 60 + preferences.quietEndMinute;

    if (preferences.quietHoursEnabled && startMinutes == endMinutes) {
      throw ArgumentError(
        'Quiet hours must have different start and end times.',
      );
    }

    final timeZone = await FlutterTimezone.getLocalTimezone();

    final updatedPreferences = preferences.copyWith(
      timeZone: timeZone.identifier,
    );

    await _preferencesDocument().set(updatedPreferences.toFirestore());
  }

  Stream<Map<String, ReminderDelivery>> watchTodayDeliveries() {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('User is not authenticated.');
    }

    final now = DateTime.now();

    final date =
        '${now.year}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';

    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('reminderDelivery')
        .doc(date)
        .snapshots()
        .map((snapshot) {
          final data = snapshot.data();

          final deliveries = <String, ReminderDelivery>{};

          if (data == null) return deliveries;

          for (final type in ['mood', 'journal']) {
            final delivery = data[type];

            if (delivery is Map<String, dynamic>) {
              deliveries[type] = ReminderDelivery.fromFirestore(delivery);
            }
          }

          return deliveries;
        });
  }

  Stream<List<Reminder>> watchReminders() {
    return _remindersCollection()
        .snapshots(includeMetadataChanges: true)
        .where((snapshot) => !snapshot.metadata.hasPendingWrites)
        .map((snapshot) {
          return snapshot.docs.map((document) {
            return Reminder.fromFirestore(document.id, document.data());
          }).toList();
        });
  }

  Future<void> saveReminder({
    required String type,
    required int hour,
    required int minute,
    required bool enabled,
  }) async {
    if (type != 'mood' && type != 'journal') {
      throw ArgumentError('Invalid reminder type.');
    }

    if (hour < 0 || hour > 23) {
      throw ArgumentError('Invalid reminder hour.');
    }

    if (minute < 0 || minute > 59) {
      throw ArgumentError('Invalid reminder minute.');
    }

    await _remindersCollection().doc(type).set({
      'type': type,
      'hour': hour,
      'minute': minute,
      'enabled': enabled,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}

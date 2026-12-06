import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/reminder.dart';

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

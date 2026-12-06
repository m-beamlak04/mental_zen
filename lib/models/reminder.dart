import 'package:cloud_firestore/cloud_firestore.dart';

class Reminder {
  final String id;
  final String type;
  final int hour;
  final int minute;
  final bool enabled;
  final DateTime updatedAt;

  const Reminder({
    required this.id,
    required this.type,
    required this.hour,
    required this.minute,
    required this.enabled,
    required this.updatedAt,
  });

  factory Reminder.fromFirestore(String id, Map<String, dynamic> data) {
    return Reminder(
      id: id,
      type: data['type'] as String,
      hour: data['hour'] as int,
      minute: data['minute'] as int,
      enabled: data['enabled'] as bool,
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';

class JournalEntry {
  final String id;
  final String title;
  final String body;
  final String? imagePath;
  final DateTime createdAt;
  final DateTime updatedAt;

  const JournalEntry({
    required this.id,
    required this.title,
    required this.body,
    this.imagePath,
    required this.createdAt,
    required this.updatedAt,
  });

  factory JournalEntry.fromFirestore(String id, Map<String, dynamic> data) {
    return JournalEntry(
      id: id,
      title: data['title'] as String,
      body: data['body'] as String,
      imagePath: data['imagePath'] as String?,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'body': body,
      'imagePath': imagePath,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}

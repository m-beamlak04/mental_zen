import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/journal_entry.dart';

import 'dart:io';

import 'journal_storage_service.dart';

import 'package:flutter/foundation.dart';

class JournalService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final JournalStorageService _storageService = JournalStorageService();

  CollectionReference<Map<String, dynamic>> _journalCollection() {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('User is not authenticated.');
    }

    return _firestore.collection('users').doc(user.uid).collection('journals');
  }

  void _validateEntry(String title, String body) {
    if (title.trim().isEmpty) {
      throw ArgumentError('Journal title is required.');
    }

    if (title.trim().length > 100) {
      throw ArgumentError('Title cannot exceed 100 characters.');
    }

    if (body.trim().isEmpty) {
      throw ArgumentError('Journal thoughts are required.');
    }

    if (body.trim().length > 10000) {
      throw ArgumentError('Body cannot exceed 10000 characters.');
    }
  }

  Future<String> createEntry({
    required String title,
    required String body,
    File? image,
    void Function(double)? onProgress,
  }) async {
    _validateEntry(title, body);

    final document = _journalCollection().doc();

    String? imagePath;

    try {
      if (image != null) {
        imagePath = await _storageService.uploadImage(
          entryId: document.id,
          image: image,
          onProgress: onProgress,
        );
      }

      await document.set({
        'title': title.trim(),
        'body': body.trim(),
        'imagePath': imagePath,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      return document.id;
    } catch (e) {
      if (imagePath != null) {
        try {
          await _storageService.deleteImage(imagePath);
        } catch (_) {
          debugPrint('Failed to clean up uploaded journal image.');
        }
      }

      rethrow;
    }
  }

  Future<JournalEntry?> getEntry(String id) async {
    final snapshot = await _journalCollection().doc(id).get();
    final data = snapshot.data();

    if (!snapshot.exists || data == null) {
      return null;
    }

    return JournalEntry.fromFirestore(snapshot.id, data);
  }

  Stream<List<JournalEntry>> watchEntries() {
    return _journalCollection()
        .orderBy('createdAt', descending: true)
        .snapshots(includeMetadataChanges: true)
        .where((snapshot) => !snapshot.metadata.hasPendingWrites)
        .map((snapshot) {
          return snapshot.docs.map((document) {
            return JournalEntry.fromFirestore(document.id, document.data());
          }).toList();
        });
  }

  Future<void> updateEntry({
    required String id,
    required String title,
    required String body,
  }) async {
    _validateEntry(title, body);

    await _journalCollection().doc(id).update({
      'title': title.trim(),
      'body': body.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteEntry(String id) async {
    await _journalCollection().doc(id).delete();
  }
}

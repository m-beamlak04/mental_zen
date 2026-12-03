import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/journal_entry.dart';

import 'dart:io';

import 'journal_storage_service.dart';

import 'package:flutter/foundation.dart';

class JournalConflictException implements Exception {
  final JournalEntry latestEntry;

  const JournalConflictException(this.latestEntry);
}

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
    required DateTime? expectedUpdatedAt,
    File? image,
    bool removeImage = false,
    void Function(double)? onProgress,
  }) async {
    _validateEntry(title, body);

    if (image != null && removeImage) {
      throw ArgumentError(
        'Cannot attach and remove an image at the same time.',
      );
    }

    final document = _journalCollection().doc(id);

    String? newImagePath;
    String? oldImagePath;
    String? finalImagePath;

    try {
      if (image != null) {
        newImagePath = await _storageService.uploadImage(
          entryId: id,
          image: image,
          onProgress: onProgress,
        );
      }

      await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(document);
        final data = snapshot.data();

        if (!snapshot.exists || data == null) {
          throw StateError('Journal entry does not exist.');
        }

        final latestEntry = JournalEntry.fromFirestore(snapshot.id, data);

        if (expectedUpdatedAt == null ||
            !latestEntry.updatedAt.isAtSameMomentAs(expectedUpdatedAt)) {
          throw JournalConflictException(latestEntry);
        }

        oldImagePath = latestEntry.imagePath;

        if (newImagePath != null) {
          finalImagePath = newImagePath;
        } else if (removeImage) {
          finalImagePath = null;
        } else {
          finalImagePath = oldImagePath;
        }

        transaction.update(document, {
          'title': title.trim(),
          'body': body.trim(),
          'imagePath': finalImagePath,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
    } catch (e) {
      if (newImagePath != null) {
        try {
          await _storageService.deleteImage(newImagePath);
        } catch (_) {
          debugPrint('Failed to clean up replacement image.');
        }
      }

      rethrow;
    }

    final previousImagePath = oldImagePath;

    if (previousImagePath != null && previousImagePath != finalImagePath) {
      try {
        await _storageService.deleteImage(previousImagePath);
      } catch (_) {
        debugPrint('Failed to clean up previous journal image.');
      }
    }
  }

  Future<void> deleteEntry(String id) async {
    final document = _journalCollection().doc(id);
    final snapshot = await document.get();
    final imagePath = snapshot.data()?['imagePath'] as String?;

    await document.delete();

    if (imagePath != null) {
      try {
        await _storageService.deleteImage(imagePath);
      } catch (_) {
        debugPrint('Failed to delete associated journal image.');
      }
    }
  }

  Future<void> deleteAllEntries() async {
    final collection = _journalCollection();

    while (true) {
      final snapshot = await collection
          .limit(100)
          .get(const GetOptions(source: Source.server));

      if (snapshot.docs.isEmpty) {
        break;
      }

      for (final document in snapshot.docs) {
        final imagePath = document.data()['imagePath'] as String?;

        if (imagePath != null) {
          await _storageService.deleteImage(imagePath);
        }

        await document.reference.delete();
      }
    }
    await _storageService.deleteAllJournalImages();
  }
}

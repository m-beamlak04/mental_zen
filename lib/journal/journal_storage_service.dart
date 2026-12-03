import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

import 'dart:typed_data';

class JournalStorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String getImageContentType(File image) {
    final path = image.path.toLowerCase();

    if (path.endsWith('.jpg') || path.endsWith('.jpeg')) {
      return 'image/jpeg';
    }

    if (path.endsWith('.png')) {
      return 'image/png';
    }

    if (path.endsWith('.webp')) {
      return 'image/webp';
    }

    throw ArgumentError('Unsupported image format.');
  }

  Future<String> uploadImage({
    required String entryId,
    required File image,
    void Function(double)? onProgress,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('User is not authenticated.');
    }

    final imageSize = await image.length();

    if (imageSize == 0) {
      throw ArgumentError('Image cannot be empty.');
    }

    if (imageSize > 5 * 1024 * 1024) {
      throw ArgumentError('Image must be 5 MB or smaller.');
    }

    final contentType = getImageContentType(image);
    final extension = contentType.split('/').last;

    final imageId = DateTime.now().microsecondsSinceEpoch;

    final imagePath =
        'users/${user.uid}/journals/$entryId/image_$imageId.$extension';

    final reference = _storage.ref(imagePath);

    final uploadTask = reference.putFile(
      image,
      SettableMetadata(contentType: contentType),
    );

    final subscription = uploadTask.snapshotEvents.listen((snapshot) {
      if (snapshot.totalBytes > 0) {
        onProgress?.call(snapshot.bytesTransferred / snapshot.totalBytes);
      }
    }, onError: (Object error) {});

    try {
      await uploadTask;
      return reference.fullPath;
    } finally {
      await subscription.cancel();
    }
  }

  Future<Uint8List?> downloadImage(String imagePath) async {
    return await _storage.ref(imagePath).getData(5 * 1024 * 1024);
  }

  Future<void> deleteImage(String imagePath) async {
    try {
      await _storage.ref(imagePath).delete();
    } on FirebaseException catch (e) {
      if (e.code != 'object-not-found') {
        rethrow;
      }
    }
  }

  Future<void> deleteAllJournalImages() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('User is not authenticated.');
    }

    final reference = _storage.ref('users/${user.uid}/journals');

    await _deleteFolderContents(reference);
  }

  Future<void> _deleteFolderContents(Reference reference) async {
    final result = await reference.listAll();

    for (final item in result.items) {
      await deleteImage(item.fullPath);
    }

    for (final folder in result.prefixes) {
      await _deleteFolderContents(folder);
    }
  }
}

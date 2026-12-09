import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/wellness_resource.dart';

class WellnessService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> _savedResourcesCollection() {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('User is not authenticated.');
    }

    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('savedResources');
  }

  Stream<List<WellnessResource>> watchResources({String? category}) {
    Query<Map<String, dynamic>> query = _firestore.collection(
      'wellnessResources',
    );

    if (category != null && category != 'All' && category != 'Saved') {
      query = query.where('category', isEqualTo: category);
    }

    return query.orderBy('title').snapshots().map((snapshot) {
      return snapshot.docs.map((document) {
        return WellnessResource.fromFirestore(document.id, document.data());
      }).toList();
    });
  }

  Stream<Set<String>> watchSavedResources() {
    return _savedResourcesCollection().snapshots().map((snapshot) {
      return snapshot.docs.map((document) => document.id).toSet();
    });
  }

  Future<void> saveResource(String resourceId) async {
    await _savedResourcesCollection().doc(resourceId).set({
      'savedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> removeSavedResource(String resourceId) async {
    await _savedResourcesCollection().doc(resourceId).delete();
  }
}

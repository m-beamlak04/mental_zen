import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/journal_draft.dart';

class JournalDraftService {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  String _draftKey(String uid, String? entryId) {
    return 'journal_draft_${uid}_${entryId ?? "new"}';
  }

  Future<void> saveDraft({
    required String uid,
    String? entryId,
    required JournalDraft draft,
  }) async {
    await _storage.write(
      key: _draftKey(uid, entryId),
      value: jsonEncode(draft.toJson()),
    );
  }

  Future<JournalDraft?> loadDraft({
    required String uid,
    String? entryId,
  }) async {
    final data = await _storage.read(key: _draftKey(uid, entryId));

    if (data == null) {
      return null;
    }

    return JournalDraft.fromJson(jsonDecode(data) as Map<String, dynamic>);
  }

  Future<void> clearDraft({required String uid, String? entryId}) async {
    await _storage.delete(key: _draftKey(uid, entryId));
  }

  Future<void> clearAllDrafts({required String uid}) async {
    final storedData = await _storage.readAll();
    final prefix = 'journal_draft_${uid}_';

    for (final key in storedData.keys) {
      if (key.startsWith(prefix)) {
        await _storage.delete(key: key);
      }
    }
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/connection_guard.dart';
import '../models/saved_search.dart';

abstract class SavedSearchRepository {
  Stream<List<SavedSearch>> watch(String uid);
  Future<void> save(String uid, List<SavedSearch> entries);
}

class FirestoreSavedSearchRepository implements SavedSearchRepository {
  FirestoreSavedSearchRepository([FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      _db.collection('saved_searches').doc(uid);

  @override
  Stream<List<SavedSearch>> watch(String uid) =>
      _doc(uid).snapshots().map((s) {
        final raw = s.data()?['entries'];
        return [
          if (raw is List)
            for (final e in raw) ?SavedSearch.fromMap(e),
        ];
      });

  @override
  Future<void> save(String uid, List<SavedSearch> entries) => whenOnline(
    _db,
    () => _doc(uid).set({
      'entries': [for (final e in entries) e.toMap()],
      'updatedAt': FieldValue.serverTimestamp(),
    }),
  );
}

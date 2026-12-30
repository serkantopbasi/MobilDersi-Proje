import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/connection_guard.dart';

/// Favori ilanlar (docs/modules/items.md "Favoriler").
abstract class FavoriteRepository {
  /// [uid] kullanıcısının favori ilan kimlikleri, en yeni eklenen önce.
  Stream<List<String>> watch(String uid);
  Future<void> add(String uid, String itemId);
  Future<void> remove(String uid, String itemId);
}

class FirestoreFavoriteRepository implements FavoriteRepository {
  FirestoreFavoriteRepository([FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('favorites');

  @override
  Stream<List<String>> watch(String uid) =>
      _col.where('userId', isEqualTo: uid).snapshots().map((s) {
        // Sunucu zamanı henüz yazılmamış kayıt en yenidir.
        DateTime at(Map<String, dynamic> d) =>
            (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime(9999);
        final docs = [for (final d in s.docs) d.data()]
          ..sort((a, b) => at(b).compareTo(at(a)));
        return [
          for (final d in docs)
            if (d['itemId'] case final String id) id,
        ];
      });

  @override
  Future<void> add(String uid, String itemId) => whenOnline(
    _db,
    () => _col.doc('${uid}_$itemId').set({
      'userId': uid,
      'itemId': itemId,
      'createdAt': FieldValue.serverTimestamp(),
    }),
  );

  @override
  Future<void> remove(String uid, String itemId) =>
      whenOnline(_db, () => _col.doc('${uid}_$itemId').delete());
}

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/item.dart';

/// İlan veri erişimi (docs/prompts/items.md §4.3).
abstract class ItemRepository {
  Stream<List<Item>> watchActive();
  Stream<List<Item>> watchMine(String uid);
  Stream<List<Item>> watchPending();

  /// Şikayet eşiğine ulaşıp incelemeye alınanlar (yalnız ekip).
  Stream<List<Item>> watchUnderReview();

  /// Yeni ilanın kimliğini döndürür. Durum her zaman `pending`.
  Future<String> create(
    ItemDraft d,
    String uid, {
    required List<String> keywords,
    required DateTime expiresAt,
  });

  /// Sahibi düzenler: durum `pending` olur, ret gerekçesi silinir.
  Future<void> update(
    String id,
    ItemDraft d, {
    required List<String> keywords,
    required DateTime expiresAt,
  });

  Future<void> close(String id);
  Future<void> delete(String id);
  Future<void> approve(String id, String reviewerUid, DateTime expiresAt);
  Future<void> reject(String id, String reviewerUid, String reason);
}

class FirestoreItemRepository implements ItemRepository {
  FirestoreItemRepository([FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  CollectionReference<Map<String, dynamic>> get _col => _db.collection('items');

  Stream<List<Item>> _map(Query<Map<String, dynamic>> q) => q.snapshots().map(
    (s) => [for (final d in s.docs) Item.fromMap(d.id, d.data())],
  );

  @override
  Stream<List<Item>> watchActive() => _map(
    _col
        .where('status', isEqualTo: ItemStatus.active.value)
        .orderBy('createdAt', descending: true)
        .limit(200),
  );

  @override
  Stream<List<Item>> watchMine(String uid) => _map(
    _col
        .where('createdBy', isEqualTo: uid)
        .orderBy('createdAt', descending: true),
  );

  @override
  Stream<List<Item>> watchUnderReview() =>
      _map(_col.where('status', isEqualTo: ItemStatus.underReview.value));

  @override
  Stream<List<Item>> watchPending() => _map(
    _col
        .where('status', isEqualTo: ItemStatus.pending.value)
        .orderBy('createdAt', descending: true),
  );

  Map<String, dynamic> _content(ItemDraft d, List<String> keywords) => {
    'title': d.title,
    'description': d.description,
    'categoryId': d.categoryId,
    'categoryName': d.categoryName,
    'districtId': d.districtId,
    'districtName': d.districtName,
    if (d.neighborhoodId != null) 'neighborhoodId': d.neighborhoodId,
    'eventDate': Timestamp.fromDate(d.eventDate),
    if (d.currentLocationNote != null)
      'currentLocationNote': d.currentLocationNote,
    'keywords': keywords,
    if (d.location != null) 'location': GeoPoint(d.location!.lat, d.location!.lng),
  };

  @override
  Future<String> create(
    ItemDraft d,
    String uid, {
    required List<String> keywords,
    required DateTime expiresAt,
  }) async {
    final ref = await _col.add({
      'type': d.type.name,
      'status': ItemStatus.pending.value,
      ..._content(d, keywords),
      'photoCount': 0,
      'reportCount': 0,
      'expiresAt': Timestamp.fromDate(expiresAt),
      'createdBy': uid,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  @override
  Future<void> update(
    String id,
    ItemDraft d, {
    required List<String> keywords,
    required DateTime expiresAt,
  }) {
    // İsteğe bağlı alanlar boşaltılırsa belgeden silinir.
    return _col.doc(id).update({
      ..._content(d, keywords),
      if (d.neighborhoodId == null) 'neighborhoodId': FieldValue.delete(),
      if (d.currentLocationNote == null)
        'currentLocationNote': FieldValue.delete(),
      if (d.location == null) 'location': FieldValue.delete(),
      'status': ItemStatus.pending.value,
      'rejectionReason': FieldValue.delete(),
      'expiresAt': Timestamp.fromDate(expiresAt),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> close(String id) => _col.doc(id).update({
    'status': ItemStatus.closed.value,
    'updatedAt': FieldValue.serverTimestamp(),
  });

  @override
  Future<void> delete(String id) => _col.doc(id).delete();

  @override
  Future<void> approve(String id, String reviewerUid, DateTime expiresAt) =>
      _col.doc(id).update({
        'status': ItemStatus.active.value,
        'expiresAt': Timestamp.fromDate(expiresAt),
        'reviewedBy': reviewerUid,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  @override
  Future<void> reject(String id, String reviewerUid, String reason) =>
      _col.doc(id).update({
        'status': ItemStatus.rejected.value,
        'rejectionReason': reason,
        'reviewedBy': reviewerUid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
}

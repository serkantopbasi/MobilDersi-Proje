import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/connection_guard.dart';
import '../models/item.dart';
import 'audit_entry.dart';

/// İlan veri erişimi (docs/prompts/items.md §4.3).
abstract class ItemRepository {
  /// Yayındaki [type] ilanları, en yeni önce; [limit] yoksa tümü.
  Stream<List<Item>> watchActive(ItemType type, {int? limit});

  /// Süresi dolmamış yayınların sunucudaki sayısı.
  Future<int> countActive(ItemType type);

  /// Yayındaki tüm ilanlar, bir kez (eşleşme önerisi).
  Future<List<Item>> fetchActive();

  /// Tek ilan; belge yoksa `null`, okunamıyorsa hata.
  Stream<Item?> watchItem(String id);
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

  /// Süresi dolan yayını yeniden onaya gönderir.
  Future<void> renew(String id);
  Future<void> delete(String id);
  Future<void> approve(String id, String reviewerUid, DateTime expiresAt);
  Future<void> reject(String id, String reviewerUid, String reason);

  /// Yayındaki ilanı gerekçeyle kaldırır (ekip).
  Future<void> remove(String id, String reviewerUid, String reason);
}

class FirestoreItemRepository implements ItemRepository {
  FirestoreItemRepository(this._actor, [FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;

  final AuditActor _actor;
  final FirebaseFirestore _db;
  CollectionReference<Map<String, dynamic>> get _col => _db.collection('items');

  Stream<List<Item>> _map(Query<Map<String, dynamic>> q) => q.snapshots().map(
    (s) => [for (final d in s.docs) Item.fromMap(d.id, d.data())],
  );

  @override
  Stream<List<Item>> watchActive(ItemType type, {int? limit}) {
    final q = _activeOf(type).orderBy('createdAt', descending: true);
    return _map(limit == null ? q : q.limit(limit));
  }

  Query<Map<String, dynamic>> _activeOf(ItemType type) => _col
      .where('status', isEqualTo: ItemStatus.active.value)
      .where('type', isEqualTo: type.name);

  @override
  Future<int> countActive(ItemType type) async {
    final snap = await _activeOf(
      type,
    ).where('expiresAt', isGreaterThan: Timestamp.now()).count().get();
    return snap.count ?? 0;
  }

  @override
  Future<List<Item>> fetchActive() async {
    final snap = await _col
        .where('status', isEqualTo: ItemStatus.active.value)
        .get();
    return [for (final d in snap.docs) Item.fromMap(d.id, d.data())];
  }

  @override
  Stream<Item?> watchItem(String id) => _col.doc(id).snapshots().map((d) {
    final data = d.data();
    return data == null ? null : Item.fromMap(d.id, data);
  });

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
    if (d.location != null)
      'location': GeoPoint(d.location!.lat, d.location!.lng),
  };

  @override
  Future<String> create(
    ItemDraft d,
    String uid, {
    required List<String> keywords,
    required DateTime expiresAt,
  }) => whenOnline(_db, () async {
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
  });

  @override
  Future<void> update(
    String id,
    ItemDraft d, {
    required List<String> keywords,
    required DateTime expiresAt,
  }) => whenOnline(_db, () {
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
  });

  @override
  Future<void> close(String id) => whenOnline(
    _db,
    () => _col.doc(id).update({
      'status': ItemStatus.closed.value,
      // Yayından kalkan ilanın konumu silinir (docs/modules/privacy.md §2).
      'location': FieldValue.delete(),
      'updatedAt': FieldValue.serverTimestamp(),
    }),
  );

  @override
  Future<void> renew(String id) => whenOnline(
    _db,
    () => _col.doc(id).update({
      'status': ItemStatus.pending.value,
      'updatedAt': FieldValue.serverTimestamp(),
    }),
  );

  @override
  Future<void> delete(String id) =>
      whenOnline(_db, () => _col.doc(id).delete());

  @override
  Future<void> approve(String id, String reviewerUid, DateTime expiresAt) =>
      _review(id, 'item.approve', {
        'status': ItemStatus.active.value,
        'expiresAt': Timestamp.fromDate(expiresAt),
        'reviewedBy': reviewerUid,
      });

  @override
  Future<void> reject(String id, String reviewerUid, String reason) =>
      _review(id, 'item.reject', {
        'status': ItemStatus.rejected.value,
        'rejectionReason': reason,
        'reviewedBy': reviewerUid,
      }, note: reason);

  @override
  Future<void> remove(String id, String reviewerUid, String reason) =>
      _review(id, 'item.remove', {
        'status': ItemStatus.removed.value,
        'location': FieldValue.delete(),
        'rejectionReason': reason,
        'reviewedBy': reviewerUid,
      }, note: reason);

  /// Karar ve günlük kaydı tek toplu işlemde yazılır.
  Future<void> _review(
    String id,
    String action,
    Map<String, Object> changes, {
    String? note,
  }) => whenOnline(_db, () async {
    final title = (await _col.doc(id).get()).data()?['title'];
    final (log, entry) = auditEntry(
      _db,
      _actor,
      action: action,
      collection: 'items',
      targetId: id,
      after: {
        'title': title is String ? title : '',
        'status': changes['status']!,
        'note': ?note,
      },
    );
    await (_db.batch()
          ..update(_col.doc(id), {
            ...changes,
            'updatedAt': FieldValue.serverTimestamp(),
          })
          ..set(log, entry))
        .commit();
  });
}

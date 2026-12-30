import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/connection_guard.dart';
import '../core/reference_seed.dart';
import '../models/reference_models.dart';
import 'audit_entry.dart';

/// Referans veri erişimi (docs/prompts/reference-data.md §4.2).
abstract class ReferenceRepository {
  Stream<List<ItemCategory>> watchCategories();
  Stream<List<District>> watchDistricts();
  Stream<List<Neighborhood>> watchNeighborhoods();
  Stream<List<DropOffPoint>> watchDropOffPoints();

  /// `id` boşsa yeni belge oluşturur, doluysa üzerine yazar.
  Future<void> saveCategory(ItemCategory c);
  Future<void> saveDistrict(District d);
  Future<void> saveNeighborhood(Neighborhood n);
  Future<void> saveDropOffPoint(DropOffPoint p);

  /// Yalnızca olmayan varsayılan kayıtları yazar; yazılan belge sayısını döndürür.
  Future<int> seedDefaults();
}

class FirestoreReferenceRepository implements ReferenceRepository {
  FirestoreReferenceRepository(this._actor, [FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;

  final AuditActor _actor;
  final FirebaseFirestore _db;

  Stream<List<T>> _watch<T>(
    String col,
    T Function(String, Map<String, dynamic>) from,
  ) => _db
      .collection(col)
      .snapshots()
      .map((s) => [for (final d in s.docs) from(d.id, d.data())]);

  /// Tanım ve günlük kaydı tek toplu işlemde yazılır.
  Future<void> _save(String col, String id, Map<String, dynamic> data) =>
      whenOnline(_db, () {
        final doc = id.isEmpty
            ? _db.collection(col).doc()
            : _db.collection(col).doc(id);
        final kind = col == 'drop_off_points' ? 'drop_off_point' : 'reference';
        final (log, entry) = auditEntry(
          _db,
          _actor,
          action: '$kind.${id.isEmpty ? 'create' : 'update'}',
          collection: col,
          targetId: doc.id,
          after: {
            'title': data['name'] as String,
            'isActive': data['isActive'] as bool,
          },
        );
        return (_db.batch()
              ..set(doc, data)
              ..set(log, entry))
            .commit();
      });

  @override
  Stream<List<ItemCategory>> watchCategories() =>
      _watch('categories', ItemCategory.fromMap);
  @override
  Stream<List<District>> watchDistricts() =>
      _watch('districts', District.fromMap);
  @override
  Stream<List<Neighborhood>> watchNeighborhoods() =>
      _watch('neighborhoods', Neighborhood.fromMap);
  @override
  Stream<List<DropOffPoint>> watchDropOffPoints() =>
      _watch('drop_off_points', DropOffPoint.fromMap);

  @override
  Future<void> saveCategory(ItemCategory c) =>
      _save('categories', c.id, c.toMap());
  @override
  Future<void> saveDistrict(District d) => _save('districts', d.id, d.toMap());
  @override
  Future<void> saveNeighborhood(Neighborhood n) =>
      _save('neighborhoods', n.id, n.toMap());
  @override
  Future<void> saveDropOffPoint(DropOffPoint p) =>
      _save('drop_off_points', p.id, p.toMap());

  @override
  Future<int> seedDefaults() => whenOnline(_db, () async {
    // Teslim noktası kuralı ilçenin var olmasını ister; ilçeler önce yazılır.
    final base = await _seed({
      'categories': {
        for (final e in seedCategories.entries) e.key: e.value.toMap,
      },
      'districts': {
        for (final e in seedDistricts.entries) e.key: e.value.toMap,
      },
    });
    final points = await _seed({
      'drop_off_points': {
        for (final e in seedDropOffPoints.entries) e.key: e.value.toMap,
      },
    });
    final current = await _db.collection('neighborhoods').get();
    final neighborhoods = await _seed({
      'neighborhoods': {
        for (final e in seedNeighborhoods([
          for (final d in current.docs) Neighborhood.fromMap(d.id, d.data()),
        ]).entries)
          e.key: e.value.toMap,
      },
    });
    return base + points + neighborhoods;
  });

  /// Olmayan kayıtları yazar; her parça günlüğüyle birlikte tek toplu işlemdir.
  /// (Toplu işlem sınırı 500 yazmadır.)
  Future<int> _seed(
    Map<String, Map<String, Map<String, dynamic> Function()>> collections,
  ) async {
    final writes =
        <(DocumentReference<Map<String, dynamic>>, Map<String, dynamic>)>[];
    for (final MapEntry(key: col, value: items) in collections.entries) {
      final existing = (await _db.collection(col).get()).docs
          .map((d) => d.id)
          .toSet();
      items.forEach((id, toMap) {
        if (!existing.contains(id)) {
          writes.add((_db.collection(col).doc(id), toMap()));
        }
      });
    }
    for (var start = 0; start < writes.length; start += 400) {
      final chunk = writes.skip(start).take(400).toList();
      final batch = _db.batch();
      for (final (ref, data) in chunk) {
        batch.set(ref, data);
      }
      final (log, entry) = auditEntry(
        _db,
        _actor,
        action: 'reference.seed',
        collection: 'reference',
        targetId: 'defaults',
        after: {'count': chunk.length},
      );
      batch.set(log, entry);
      await batch.commit();
    }
    return writes.length;
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/reference_seed.dart';
import '../models/reference_models.dart';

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
  FirestoreReferenceRepository([FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Stream<List<T>> _watch<T>(
    String col,
    T Function(String, Map<String, dynamic>) from,
  ) => _db
      .collection(col)
      .snapshots()
      .map((s) => [for (final d in s.docs) from(d.id, d.data())]);

  Future<void> _save(String col, String id, Map<String, dynamic> data) {
    final ref = _db.collection(col);
    return id.isEmpty ? ref.add(data) : ref.doc(id).set(data);
  }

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
  Future<int> seedDefaults() async {
    final batch = _db.batch();
    var count = 0;
    Future<void> seed(String col, Map<String, dynamic Function()> items) async {
      final existing = (await _db.collection(col).get()).docs
          .map((d) => d.id)
          .toSet();
      items.forEach((id, toMap) {
        if (!existing.contains(id)) {
          batch.set(_db.collection(col).doc(id), toMap());
          count++;
        }
      });
    }

    await seed('categories', {
      for (final e in seedCategories.entries) e.key: e.value.toMap,
    });
    await seed('districts', {
      for (final e in seedDistricts.entries) e.key: e.value.toMap,
    });
    if (count > 0) await batch.commit();
    return count;
  }
}

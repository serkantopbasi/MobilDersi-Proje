import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/item.dart';

abstract class StatsRepository {
  /// Tüm ilanlar, tek seferlik (yalnız ekip okuyabilir).
  Future<List<Item>> fetchAllItems();
}

class FirestoreStatsRepository implements StatsRepository {
  FirestoreStatsRepository([FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  @override
  Future<List<Item>> fetchAllItems() async {
    final s = await _db.collection('items').get();
    return [for (final d in s.docs) Item.fromMap(d.id, d.data())];
  }
}

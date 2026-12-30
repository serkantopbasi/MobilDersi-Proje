import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/connection_guard.dart';
import '../core/photo_compress.dart';
import '../models/item_photo.dart';

/// Kaydedilecek sıradaki tek fotoğraf; [originalOrder] zaten kayıtlı yuvasıdır.
class PhotoSlot {
  const PhotoSlot(this.bytes, {this.originalOrder});

  final Uint8List bytes;
  final int? originalOrder;
}

abstract class PhotoRepository {
  /// `order` 0..count-1 belgelerini okur; bozuk/eksik olanlar atlanır.
  Future<List<ItemPhoto>> load(String itemId, int count);

  /// Tek batch: değişen yuvalar yazılır, fazlalar silinir, `photoCount` güncellenir.
  Future<void> save(
    String itemId,
    String uid,
    List<PhotoSlot> photos,
    int previousCount,
  );
}

class FirestorePhotoRepository implements PhotoRepository {
  FirestorePhotoRepository([FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _doc(String itemId, int order) =>
      _db.collection('item_photos').doc('${itemId}_$order');

  @override
  Future<List<ItemPhoto>> load(String itemId, int count) async {
    final snaps = await Future.wait([
      for (var i = 0; i < count && i < maxPhotos; i++) _doc(itemId, i).get(),
    ]);
    return [
      for (final s in snaps)
        if (s.exists) ?ItemPhoto.fromMap(s.id, s.data()!),
    ];
  }

  @override
  Future<void> save(
    String itemId,
    String uid,
    List<PhotoSlot> photos,
    int previousCount,
  ) => whenOnline(_db, () {
    final plan = planPhotoWrites([
      for (final p in photos) p.originalOrder,
    ], previousCount);
    final batch = _db.batch();
    for (final i in plan.writes) {
      batch.set(_doc(itemId, i), {
        'itemId': itemId,
        'order': i,
        'inlineData': encodePhoto(photos[i].bytes),
        'sizeBytes': photos[i].bytes.length,
        'createdBy': uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    for (final i in plan.deletes) {
      batch.delete(_doc(itemId, i));
    }
    batch.update(_db.collection('items').doc(itemId), {
      'photoCount': photos.length,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return batch.commit();
  });
}

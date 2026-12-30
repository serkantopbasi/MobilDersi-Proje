import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/connection_guard.dart';
import '../models/live_location.dart';
import '../services/location_service.dart';

/// Teslimde süreli canlı konum (docs/prompts/location.md §6.3).
abstract class LiveLocationRepository {
  /// Karşı tarafın konumu; belge yoksa/bozuksa `null`.
  Stream<LiveLocation?> watchPeer(String handoverId, String peerUid);

  Future<void> start(
    String handoverId,
    String uid,
    GeoFix fix,
    DateTime expiresAt,
  );
  Future<void> push(String handoverId, String uid, GeoFix fix);

  /// Paylaşımı durdurur (belgeyi siler).
  Future<void> stop(String handoverId, String uid);

  /// Artakalan belgeyi temizlemeyi dener (privacy.md §2); kural reddederse sessizdir.
  Future<void> purge(String handoverId, String uid);
}

class FirestoreLiveLocationRepository implements LiveLocationRepository {
  FirestoreLiveLocationRepository([FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _doc(String hid, String uid) => _db
      .collection('handovers')
      .doc(hid)
      .collection('live_locations')
      .doc(uid);

  @override
  Stream<LiveLocation?> watchPeer(String handoverId, String peerUid) =>
      _doc(handoverId, peerUid).snapshots().map((s) {
        final d = s.data();
        return d == null ? null : LiveLocation.fromMap(s.id, d);
      });

  @override
  Future<void> start(
    String handoverId,
    String uid,
    GeoFix fix,
    DateTime expiresAt,
  ) => whenOnline(_db, () {
    final now = FieldValue.serverTimestamp();
    return _doc(handoverId, uid).set({
      'uid': uid,
      'location': GeoPoint(fix.pos.lat, fix.pos.lng),
      'accuracy': fix.accuracy,
      'startedAt': now,
      'expiresAt': Timestamp.fromDate(expiresAt),
      'updatedAt': now,
    });
  });

  @override
  Future<void> push(String handoverId, String uid, GeoFix fix) =>
      _doc(handoverId, uid).update({
        'location': GeoPoint(fix.pos.lat, fix.pos.lng),
        'accuracy': fix.accuracy,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  @override
  Future<void> stop(String handoverId, String uid) =>
      _doc(handoverId, uid).delete();

  @override
  Future<void> purge(String handoverId, String uid) async {
    try {
      await _doc(handoverId, uid).delete();
    } on FirebaseException catch (_) {}
  }
}

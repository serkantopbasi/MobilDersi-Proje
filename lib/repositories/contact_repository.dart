import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/connection_guard.dart';

/// Teslimde paylaşılan telefon (`handovers/{id}/contacts/{uid}`).
abstract class ContactRepository {
  /// Paylaşım yoksa `null`.
  Stream<String?> watch(String handoverId, String uid);
  Future<void> share(String handoverId, String uid, String phone);
  Future<void> stop(String handoverId, String uid);
}

class FirestoreContactRepository implements ContactRepository {
  FirestoreContactRepository([FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _doc(String hid, String uid) =>
      _db.collection('handovers').doc(hid).collection('contacts').doc(uid);

  @override
  Stream<String?> watch(String handoverId, String uid) => _doc(
    handoverId,
    uid,
  ).snapshots().map((d) => d.data()?['phone'] as String?);

  @override
  Future<void> share(String handoverId, String uid, String phone) => whenOnline(
    _db,
    () => _doc(
      handoverId,
      uid,
    ).set({'phone': phone, 'updatedAt': FieldValue.serverTimestamp()}),
  );

  @override
  Future<void> stop(String handoverId, String uid) =>
      whenOnline(_db, () => _doc(handoverId, uid).delete());
}

import 'package:cloud_firestore/cloud_firestore.dart';

/// Okunan bildirim kimlikleri: `notification_state/{uid}`.
abstract class NotificationRepository {
  Stream<Set<String>> watchRead(String uid);
  Future<void> saveRead(String uid, List<String> ids);
}

class FirestoreNotificationRepository implements NotificationRepository {
  FirestoreNotificationRepository([FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      _db.collection('notification_state').doc(uid);

  @override
  Stream<Set<String>> watchRead(String uid) => _doc(uid).snapshots().map((s) {
    final ids = s.data()?['readIds'];
    return ids is List ? ids.whereType<String>().toSet() : <String>{};
  });

  @override
  Future<void> saveRead(String uid, List<String> ids) => _doc(
    uid,
  ).set({'readIds': ids, 'updatedAt': FieldValue.serverTimestamp()});
}

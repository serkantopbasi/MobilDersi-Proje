import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/audit_log.dart';

abstract class AuditLogRepository {
  /// En yeni [limit] kayıt, yeniden eskiye.
  Stream<List<AuditLog>> watchRecent({int limit});
}

class FirestoreAuditLogRepository implements AuditLogRepository {
  FirestoreAuditLogRepository([FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  @override
  Stream<List<AuditLog>> watchRecent({int limit = 200}) => _db
      .collection('audit_logs')
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots()
      .map((s) => [for (final d in s.docs) AuditLog.fromMap(d.id, d.data())]);
}

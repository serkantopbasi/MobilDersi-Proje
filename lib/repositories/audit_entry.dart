import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';

/// İşlemi yapan oturum sahibi (depolara `main.dart` verir).
typedef AuditActor = AppUser? Function();

/// Yeni günlük belgesi ve içeriği; işlemle aynı toplu yazıma eklenir
/// (docs/modules/admin.md §7).
(DocumentReference<Map<String, dynamic>>, Map<String, dynamic>) auditEntry(
  FirebaseFirestore db,
  AuditActor actor, {
  required String action,
  required String collection,
  required String targetId,
  Map<String, Object> after = const {},
}) {
  final user = actor();
  if (user == null) {
    throw StateError('Oturum yok: günlük kaydı yazılamaz.');
  }
  return (
    db.collection('audit_logs').doc(),
    {
      'actorId': user.uid,
      'actorRole': user.role.name,
      'action': action,
      'targetCollection': collection,
      'targetId': targetId,
      'before': <String, Object>{},
      'after': after,
      'createdAt': FieldValue.serverTimestamp(),
    },
  );
}

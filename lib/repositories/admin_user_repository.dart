import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/connection_guard.dart';
import '../models/app_user.dart';

/// Yönetici kullanıcı işlemleri (docs/modules/admin.md §2).
abstract class AdminUserRepository {
  Stream<List<AppUser>> watchUsers();
  Future<void> setRole(AppUser actor, AppUser target, UserRole role);
  Future<void> setBlocked(AppUser actor, AppUser target, bool blocked);
}

class FirestoreAdminUserRepository implements AdminUserRepository {
  FirestoreAdminUserRepository([FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  @override
  Stream<List<AppUser>> watchUsers() => _db
      .collection('users')
      .snapshots()
      .map((s) => [for (final d in s.docs) AppUser.fromMap(d.id, d.data())]);

  @override
  Future<void> setRole(AppUser actor, AppUser target, UserRole role) => _write(
    actor,
    target,
    'user.role_change',
    {'role': target.role.name},
    {'role': role.name},
  );

  @override
  Future<void> setBlocked(AppUser actor, AppUser target, bool blocked) =>
      _write(
        actor,
        target,
        blocked ? 'user.block' : 'user.unblock',
        {'isBlocked': target.isBlocked},
        {'isBlocked': blocked},
      );

  /// Değişiklik ve günlük kaydı tek toplu işlemde yazılır.
  Future<void> _write(
    AppUser actor,
    AppUser target,
    String action,
    Map<String, Object> before,
    Map<String, Object> after,
  ) => whenOnline(_db, () {
    final batch = _db.batch()
      ..update(_db.collection('users').doc(target.uid), {
        ...after,
        'updatedAt': FieldValue.serverTimestamp(),
      })
      ..set(_db.collection('audit_logs').doc(), {
        'actorId': actor.uid,
        'actorRole': actor.role.name,
        'action': action,
        'targetCollection': 'users',
        'targetId': target.uid,
        'before': before,
        'after': after,
        'createdAt': FieldValue.serverTimestamp(),
      });
    return batch.commit();
  });
}

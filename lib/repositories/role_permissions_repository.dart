import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/connection_guard.dart';
import '../models/app_user.dart';

abstract class RolePermissionsRepository {
  /// Rol → görünür ekran kimlikleri. Belgesi olmayan rol haritada yoktur.
  Stream<Map<UserRole, Set<String>>> watch();

  Future<void> save(
    AppUser actor,
    UserRole role,
    Set<String> before,
    Set<String> after,
  );
}

class FirestoreRolePermissionsRepository implements RolePermissionsRepository {
  FirestoreRolePermissionsRepository([FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  @override
  Stream<Map<UserRole, Set<String>>> watch() => _db
      .collection('role_permissions')
      .snapshots()
      .map(
        (s) => {
          for (final d in s.docs)
            ?UserRole.values.asNameMap()[d.id]: {
              ...(d.data()['screens'] as List? ?? const []).whereType<String>(),
            },
        },
      );

  @override
  Future<void> save(
    AppUser actor,
    UserRole role,
    Set<String> before,
    Set<String> after,
  ) => whenOnline(_db, () {
    final batch = _db.batch()
      ..set(_db.collection('role_permissions').doc(role.name), {
        'screens': after.toList(),
        'updatedBy': actor.uid,
        'updatedAt': FieldValue.serverTimestamp(),
      })
      ..set(_db.collection('audit_logs').doc(), {
        'actorId': actor.uid,
        'actorRole': actor.role.name,
        'action': 'role.update',
        'targetCollection': 'role_permissions',
        'targetId': role.name,
        'before': {'screens': before.toList()},
        'after': {'screens': after.toList()},
        'createdAt': FieldValue.serverTimestamp(),
      });
    return batch.commit();
  });
}

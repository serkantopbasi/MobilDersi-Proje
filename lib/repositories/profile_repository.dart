import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/connection_guard.dart';

/// Kullanıcının kendi profilini güncellemesi (docs/modules/profile-settings.md).
abstract class ProfileRepository {
  /// Boş [phone] ve null [districtId] alanı siler.
  Future<void> update(
    String uid, {
    required String displayName,
    required String phone,
    required bool phoneVisible,
    String? districtId,
  });
}

class FirestoreProfileRepository implements ProfileRepository {
  FirestoreProfileRepository([FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  @override
  Future<void> update(
    String uid, {
    required String displayName,
    required String phone,
    required bool phoneVisible,
    String? districtId,
  }) => whenOnline(
    _db,
    () => _db.collection('users').doc(uid).update({
      'displayName': displayName,
      'phone': phone.isEmpty ? FieldValue.delete() : phone,
      'phoneVisible': phone.isNotEmpty && phoneVisible,
      'districtId': districtId ?? FieldValue.delete(),
      'updatedAt': FieldValue.serverTimestamp(),
    }),
  );
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/connection_guard.dart';

/// Kendi hesabını silme (docs/modules/account.md).
abstract class AccountRepository {
  /// Şifre yanlışsa `FirebaseAuthException` fırlatır.
  Future<void> reauthenticate(String password);

  /// Silmeyi engelleyen durumun açıklaması; engel yoksa `null`.
  Future<String?> blocker(String uid);

  /// Kişisel verileri ve giriş kimliğini siler. Yarıda kalırsa yeniden çağrılır.
  Future<void> deleteAccount(String uid);
}

class FirebaseAccountRepository implements AccountRepository {
  FirebaseAccountRepository({FirebaseAuth? auth, FirebaseFirestore? db})
    : _auth = auth ?? FirebaseAuth.instance,
      _db = db ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  static const _openDelivery =
      'Süren bir teslim var. Teslim bitince veya iptal edilince hesabınızı '
      'silebilirsiniz.';

  @override
  Future<void> reauthenticate(String password) async {
    final user = _auth.currentUser!;
    await user.reauthenticateWithCredential(
      EmailAuthProvider.credential(email: user.email!, password: password),
    );
  }

  Query<Map<String, dynamic>> _mine(String col, String field, String uid) =>
      _db.collection(col).where(field, isEqualTo: uid);

  @override
  Future<String?> blocker(String uid) async {
    const server = GetOptions(source: Source.server);
    final items = await _mine('items', 'createdBy', uid).get(server);
    if (items.docs.any(
      (d) => const ['matched', 'under_review'].contains(d.data()['status']),
    )) {
      return _openDelivery;
    }
    final claims = await _mine('claims', 'claimantId', uid).get(server);
    for (final c in claims.docs) {
      if (c.data()['status'] != 'approved') continue;
      final h = await _db.collection('handovers').doc(c.id).get(server);
      if (const ['planning', 'scheduled'].contains(h.data()?['status'])) {
        return _openDelivery;
      }
    }
    return null;
  }

  @override
  Future<void> deleteAccount(String uid) async {
    await whenOnline(_db, () async {
      await _withdrawClaims(uid);
      await _removeItems(uid);
      final favorites = await _mine('favorites', 'userId', uid).get();
      for (final d in favorites.docs) {
        await d.reference.delete();
      }
      await _db.collection('notification_state').doc(uid).delete();
      await _db.collection('saved_searches').doc(uid).delete();
      await _db.collection('users').doc(uid).delete();
    });
    await _auth.currentUser!.delete();
  }

  Future<void> _withdrawClaims(String uid) async {
    final claims = await _mine('claims', 'claimantId', uid).get();
    for (final c in claims.docs) {
      if (c.data()['status'] != 'pending') continue;
      await c.reference.update({
        'status': 'withdrawn',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> _removeItems(String uid) async {
    final items = await _mine('items', 'createdBy', uid).get();
    for (final item in items.docs) {
      var status = item.data()['status'];
      // Yayındaki ilan önce kapatılır; konumu da silinir (privacy.md §2).
      if (status == 'active') {
        await item.reference.update({
          'status': 'closed',
          'location': FieldValue.delete(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        status = 'closed';
      }
      final count = item.data()['photoCount'];
      for (var i = 0; i < (count is int ? count : 0); i++) {
        await _db.collection('item_photos').doc('${item.id}_$i').delete();
      }
      if (status == 'pending' || status == 'rejected') {
        await item.reference.delete();
      }
    }
  }
}

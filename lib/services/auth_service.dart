import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';

/// Firebase Auth + `users` koleksiyonu ile konuşan tek sınıf.
class AuthService {
  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth ?? FirebaseAuth.instance,
        _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  Future<void> signIn({required String email, required String password}) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  /// Kimliği ve `users/{uid}` profilini **birlikte** oluşturur.
  ///
  /// E-posta küçük harfe çevrilir: Firebase Auth küçük harfe çevirdiği için
  /// `firestore.rules` (`email == request.auth.token.email`) aksi halde profili reddeder.
  /// Profil yazılamazsa oluşan kimlik silinir (yarım hesap bırakılmaz).
  Future<void> register({
    required String displayName,
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final name = displayName.trim();
    final cred = await _auth.createUserWithEmailAndPassword(
      email: normalizedEmail,
      password: password,
    );
    final user = cred.user!;
    try {
      await _db.collection('users').doc(user.uid).set({
        'email': normalizedEmail,
        'displayName': name,
        'role': UserRole.user.name,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await user.updateDisplayName(name);
    } catch (_) {
      try {
        await user.delete();
      } catch (_) {
        // Silme de başarısızsa asıl hata önceliklidir.
      }
      rethrow;
    }
  }

  /// Şifre sıfırlama e-postası gönderir.
  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  Future<void> signOut() => _auth.signOut();

  Stream<AppUser?> watchProfile(String uid) =>
      _db.collection('users').doc(uid).snapshots().map(
            (s) => s.exists ? AppUser.fromMap(uid, s.data()!) : null,
          );
}

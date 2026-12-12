import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../core/auth_errors.dart';
import '../models/app_user.dart';
import '../services/auth_service.dart';

/// Oturum ve profil durumunu tutar. Ekranlar Firebase'e doğrudan erişmez.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._service) {
    _authSub = _service.authStateChanges().listen(_onAuthChanged);
  }

  final AuthService _service;
  StreamSubscription<User?>? _authSub;
  StreamSubscription<AppUser?>? _profileSub;

  bool initializing = true; // ilk oturum kontrolü bitene kadar true
  bool busy = false; // giriş/kayıt sürerken true
  String? error;
  User? firebaseUser;
  AppUser? profile;

  bool get isSignedIn => firebaseUser != null;

  void _onAuthChanged(User? user) {
    firebaseUser = user;
    _profileSub?.cancel();
    profile = null;
    if (user == null) {
      initializing = false;
      notifyListeners();
      return;
    }
    _profileSub = _service.watchProfile(user.uid).listen((p) {
      profile = p;
      initializing = false;
      notifyListeners();
    }, onError: (_) {
      initializing = false;
      notifyListeners();
    });
  }

  Future<bool> signIn(String email, String password) => _run(
        () => _service.signIn(email: email, password: password),
      );

  Future<bool> register(String name, String email, String password) => _run(
        () => _service.register(
          displayName: name,
          email: email,
          password: password,
        ),
      );

  /// Şifre sıfırlama e-postası gönderir.
  ///
  /// Güvenlik: hesap var/yok bilgisi sızdırılmaz. `user-not-found` durumunda
  /// da başarılıymış gibi davranılır (kullanıcı numaralandırma saldırısını önler).
  Future<bool> sendPasswordReset(String email) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      await _service.sendPasswordReset(email);
      return true;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') return true;
      error = authErrorMessage(e);
      return false;
    } catch (e) {
      error = authErrorMessage(e);
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() => _service.signOut();

  void clearError() {
    if (error != null) {
      error = null;
      notifyListeners();
    }
  }

  Future<bool> _run(Future<void> Function() action) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } catch (e) {
      error = authErrorMessage(e);
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _profileSub?.cancel();
    super.dispose();
  }
}

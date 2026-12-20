import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../core/auth_errors.dart';
import '../models/app_user.dart';
import '../services/auth_service.dart';

/// Oturum ve profil durumunu tutar. Ekranlar Firebase'e doğrudan erişmez.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._service, {DateTime Function()? now})
    : _now = now ?? DateTime.now {
    _authSub = _service.authStateChanges().listen(_onAuthChanged);
  }

  /// Ardışık kimlik hatası sınırı ve bekleme süresi (docs/prompts/login-screen.md §7).
  static const maxFailedAttempts = 5;
  static const lockDuration = Duration(seconds: 30);
  static const _credentialCodes = {
    'invalid-credential',
    'wrong-password',
    'user-not-found',
  };

  final AuthService _service;
  final DateTime Function() _now;
  StreamSubscription<User?>? _authSub;
  StreamSubscription<AppUser?>? _profileSub;

  bool initializing = true; // ilk oturum kontrolü bitene kadar true
  bool busy = false; // giriş/kayıt sürerken true
  String? error;
  User? firebaseUser;
  AppUser? profile;

  /// Son hatanın Firebase kodu (ör. `email-already-in-use`); ekran odak kararında kullanır.
  String? errorCode;

  /// Son hata kimlik (e-posta/şifre) hatasıysa true; ekran şifre alanını temizler.
  bool credentialError = false;
  int failedAttempts = 0;
  DateTime? _lockedUntil;

  bool get isSignedIn => firebaseUser != null;

  /// Oturumsuz ziyaretçi: `viewer` deneyimiyle uygulamaya girer
  /// (docs/prompts/guest-access.md).
  bool get isGuest => !isSignedIn && !initializing;

  bool get isLocked => _lockedUntil != null && _now().isBefore(_lockedUntil!);

  /// Kilidin bitmesine kalan süre (kilitli değilse sıfır).
  Duration get lockRemaining =>
      isLocked ? _lockedUntil!.difference(_now()) : Duration.zero;

  void _onAuthChanged(User? user) {
    firebaseUser = user;
    _profileSub?.cancel();
    profile = null;
    if (user == null) {
      initializing = false;
      notifyListeners();
      return;
    }
    _profileSub = _service
        .watchProfile(user.uid)
        .listen(
          (p) {
            profile = p;
            initializing = false;
            notifyListeners();
          },
          onError: (_) {
            initializing = false;
            notifyListeners();
          },
        );
  }

  /// Giriş yapar. Kilitliyken veya meşgulken servise istek atmaz.
  Future<bool> signIn(String email, String password) async {
    if (busy || isLocked) return false;
    busy = true;
    error = null;
    errorCode = null;
    credentialError = false;
    notifyListeners();
    try {
      await _service.signIn(email: email, password: password);
      failedAttempts = 0;
      _lockedUntil = null;
      return true;
    } on FirebaseAuthException catch (e) {
      error = authErrorMessage(e);
      errorCode = e.code;
      if (_credentialCodes.contains(e.code)) {
        credentialError = true;
        failedAttempts++;
        if (failedAttempts >= maxFailedAttempts) {
          failedAttempts = 0;
          _lockedUntil = _now().add(lockDuration);
          error = 'Çok fazla hatalı deneme yapıldı. Lütfen bekleyin.';
        }
      }
      return false;
    } catch (e) {
      error = authErrorMessage(e);
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// Hesap oluşturur (kimlik + profil). Meşgulken servise istek atmaz.
  Future<bool> register(String name, String email, String password) async {
    if (busy) return false;
    busy = true;
    error = null;
    errorCode = null;
    credentialError = false;
    notifyListeners();
    try {
      await _service.register(
        displayName: name,
        email: email,
        password: password,
      );
      return true;
    } on FirebaseException catch (e) {
      errorCode = e.code;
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

  /// Şifre sıfırlama e-postası gönderir.
  ///
  /// Güvenlik: hesap var/yok bilgisi sızdırılmaz. `user-not-found` durumunda
  /// da başarılıymış gibi davranılır (kullanıcı numaralandırma saldırısını önler).
  Future<bool> sendPasswordReset(String email) async {
    busy = true;
    error = null;
    errorCode = null;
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
      errorCode = null;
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

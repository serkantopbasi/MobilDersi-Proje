import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter/material.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/providers/auth_provider.dart';

/// Firebase gerektirmeyen sahte provider. Çağrıları kaydeder.
class FakeAuthProvider extends ChangeNotifier implements AuthProvider {
  @override
  bool initializing = false;
  @override
  bool busy = false;
  @override
  String? error;
  @override
  String? errorCode;
  @override
  User? firebaseUser;
  @override
  AppUser? profile;
  @override
  bool credentialError = false;
  @override
  int failedAttempts = 0;

  bool locked = false;
  Duration remaining = Duration.zero;

  /// signIn sonucu: false ise [error] ve [credentialError] kurulur.
  bool signInSucceeds = true;
  bool failWithCredentialError = false;

  /// register sonucu: false ise [error] ve [errorCode] kurulur.
  bool registerSucceeds = true;
  String registerErrorMessage = 'Bu e-posta ile zaten bir hesap var.';
  String registerErrorCode = 'email-already-in-use';

  @override
  bool get isSignedIn => firebaseUser != null;
  @override
  bool isGuest = false;
  @override
  bool get isLocked => locked;
  @override
  Duration get lockRemaining => remaining;

  final signInCalls = <List<String>>[];
  final registerCalls = <List<String>>[];
  final resetCalls = <String>[];

  @override
  Future<bool> signIn(String email, String password) async {
    signInCalls.add([email, password]);
    if (!signInSucceeds) {
      error = 'E-posta veya şifre hatalı.';
      credentialError = failWithCredentialError;
      notifyListeners();
    }
    return signInSucceeds;
  }

  @override
  Future<bool> register(String name, String email, String password) async {
    registerCalls.add([name, email, password]);
    if (!registerSucceeds) {
      error = registerErrorMessage;
      errorCode = registerErrorCode;
      notifyListeners();
    }
    return registerSucceeds;
  }

  @override
  Future<bool> sendPasswordReset(String email) async {
    resetCalls.add(email);
    return true;
  }

  int signOutCalls = 0;

  @override
  Future<void> signOut() async {
    signOutCalls++;
  }

  @override
  void clearError() {
    if (error != null) {
      error = null;
      errorCode = null;
      notifyListeners();
    }
  }
}

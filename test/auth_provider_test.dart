import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuthException, User;
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/providers/auth_provider.dart';
import 'package:mobil_ders_projesi/services/auth_service.dart';

/// Firebase gerektirmeyen sahte servis.
class FakeAuthService implements AuthService {
  int signInCalls = 0;
  int resetCalls = 0;
  String? signInErrorCode; // null ise başarılı
  String? resetErrorCode;
  String? registerErrorCode;
  int registerCalls = 0;
  Completer<void>? registerGate; // doluysa register bu tamamlanana dek bekler

  @override
  Stream<User?> authStateChanges() => const Stream.empty();

  @override
  Future<void> signIn({required String email, required String password}) async {
    signInCalls++;
    if (signInErrorCode != null) {
      throw FirebaseAuthException(code: signInErrorCode!);
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    resetCalls++;
    if (resetErrorCode != null) {
      throw FirebaseAuthException(code: resetErrorCode!);
    }
  }

  @override
  Future<void> register({
    required String displayName,
    required String email,
    required String password,
  }) async {
    registerCalls++;
    await registerGate?.future;
    if (registerErrorCode != null) {
      throw FirebaseAuthException(code: registerErrorCode!);
    }
  }

  @override
  Future<void> signOut() async {}

  @override
  Stream<AppUser?> watchProfile(String uid) => const Stream.empty();
}

void main() {
  late FakeAuthService service;
  late DateTime now;
  late AuthProvider provider;

  setUp(() {
    service = FakeAuthService();
    now = DateTime(2026, 1, 1, 12);
    provider = AuthProvider(service, now: () => now);
  });

  tearDown(() => provider.dispose());

  Future<void> failTimes(int n, {String code = 'invalid-credential'}) async {
    service.signInErrorCode = code;
    for (var i = 0; i < n; i++) {
      await provider.signIn('a@b.co', '123456');
    }
  }

  test('P-1: 5 ardışık kimlik hatası kilitler, mesaj kilit metnidir', () async {
    await failTimes(4);
    expect(provider.isLocked, isFalse);
    await failTimes(1);
    expect(provider.isLocked, isTrue);
    expect(provider.error, 'Çok fazla hatalı deneme yapıldı. Lütfen bekleyin.');
    expect(provider.lockRemaining, AuthProvider.lockDuration);
  });

  test('P-2: ağ hatası sayacı artırmaz', () async {
    await failTimes(6, code: 'network-request-failed');
    expect(provider.isLocked, isFalse);
    expect(provider.failedAttempts, 0);
    expect(provider.credentialError, isFalse);
    expect(provider.error, 'İnternet bağlantısı yok. Bağlantınızı kontrol edin.');
  });

  test('P-3: başarılı giriş sayacı sıfırlar', () async {
    await failTimes(3);
    expect(provider.failedAttempts, 3);
    service.signInErrorCode = null;
    final ok = await provider.signIn('a@b.co', '123456');
    expect(ok, isTrue);
    expect(provider.failedAttempts, 0);
  });

  test('P-4: 30 sn sonra kilit açılır', () async {
    await failTimes(5);
    expect(provider.isLocked, isTrue);
    now = now.add(const Duration(seconds: 29));
    expect(provider.isLocked, isTrue);
    now = now.add(const Duration(seconds: 2));
    expect(provider.isLocked, isFalse);
    expect(provider.lockRemaining, Duration.zero);
  });

  test('P-5: kilitliyken signIn servise istek atmaz', () async {
    await failTimes(5);
    final before = service.signInCalls;
    final ok = await provider.signIn('a@b.co', '123456');
    expect(ok, isFalse);
    expect(service.signInCalls, before);
  });

  test('P-6: sıfırlamada user-not-found başarı sayılır, hata yok', () async {
    service.resetErrorCode = 'user-not-found';
    final ok = await provider.sendPasswordReset('yok@ornek.com');
    expect(ok, isTrue);
    expect(provider.error, isNull);
  });

  test('P-7: sıfırlamada ağ hatası başarısız ve Türkçe mesaj', () async {
    service.resetErrorCode = 'network-request-failed';
    final ok = await provider.sendPasswordReset('a@b.co');
    expect(ok, isFalse);
    expect(provider.error, 'İnternet bağlantısı yok. Bağlantınızı kontrol edin.');
  });

  test('P-8: register başarı → true, hata yok', () async {
    final ok = await provider.register('Ali Veli', 'a@b.co', 'Sifre123');
    expect(ok, isTrue);
    expect(provider.error, isNull);
    expect(provider.busy, isFalse);
  });

  test('P-9: email-already-in-use → false, Türkçe mesaj, errorCode kurulu',
      () async {
    service.registerErrorCode = 'email-already-in-use';
    final ok = await provider.register('Ali Veli', 'a@b.co', 'Sifre123');
    expect(ok, isFalse);
    expect(provider.error, 'Bu e-posta ile zaten bir hesap var.');
    expect(provider.errorCode, 'email-already-in-use');
  });

  test('P-10: kayıt hataları giriş deneme sayacını artırmaz', () async {
    service.registerErrorCode = 'invalid-credential';
    for (var i = 0; i < 6; i++) {
      await provider.register('Ali Veli', 'a@b.co', 'Sifre123');
    }
    expect(provider.failedAttempts, 0);
    expect(provider.isLocked, isFalse);
  });

  test('P-11: busy iken ikinci register servise istek atmaz', () async {
    service.registerGate = Completer<void>();
    final first = provider.register('Ali Veli', 'a@b.co', 'Sifre123');
    await Future<void>.delayed(Duration.zero);
    expect(provider.busy, isTrue);
    final second = await provider.register('Ali Veli', 'a@b.co', 'Sifre123');
    expect(second, isFalse);
    expect(service.registerCalls, 1);
    service.registerGate!.complete();
    expect(await first, isTrue);
  });
}

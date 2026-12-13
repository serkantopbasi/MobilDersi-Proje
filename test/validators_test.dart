import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/core/validators.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';

void main() {
  group('validateEmail', () {
    test('boş ve geçersiz e-postayı reddeder', () {
      expect(validateEmail(''), isNotNull);
      expect(validateEmail('abc'), isNotNull);
      expect(validateEmail('a@b'), isNotNull);
    });
    test('geçerli e-postayı kabul eder', () {
      expect(validateEmail('ali@ornek.com'), isNull);
    });
    test('254 karakteri aşan e-postayı reddeder', () {
      expect(validateEmail('${'a' * 250}@b.co'), isNotNull);
    });
  });

  group('validatePassword (giriş)', () {
    test('6 karakterden kısa şifreyi reddeder', () {
      expect(validatePassword('12345'), isNotNull);
    });
    test('6+ karakteri kabul eder', () {
      expect(validatePassword('123456'), isNull);
    });
  });

  test('V-1 normalizeName kırpar ve art arda boşlukları teke indirir', () {
    expect(normalizeName('  Ali    Veli  '), 'Ali Veli');
    expect(normalizeName('   '), '');
  });

  group('V-2 validateName', () {
    test('boş, kısa ve uzun adı reddeder', () {
      expect(validateName('  '), 'Ad soyad gerekli.');
      expect(validateName('A'), 'Ad soyad 2–60 karakter olmalı.');
      expect(validateName('A' * 61), 'Ad soyad 2–60 karakter olmalı.');
    });
    test('rakam ve sembolü reddeder', () {
      expect(validateName('Ali123'), 'Ad soyad yalnızca harf içermeli.');
      expect(validateName('Ali@Veli'), 'Ad soyad yalnızca harf içermeli.');
      expect(validateName('-Ali'), 'Ad soyad yalnızca harf içermeli.');
    });
    test('Türkçe karakterli ve noktalamalı geçerli adları kabul eder', () {
      expect(validateName('Ali Veli'), isNull);
      expect(validateName('Ayşe Nur-Çelik'), isNull);
      expect(validateName("Şule O'Neil"), isNull);
      expect(validateName('  Öznur   Ğüneş  '), isNull);
    });
  });

  test('V-3 normalizeEmail kırpar ve küçük harfe çevirir', () {
    expect(normalizeEmail('  Ali@Ornek.COM '), 'ali@ornek.com');
  });

  group('V-4 validateNewPassword', () {
    test('boş, kısa, harfsiz, rakamsız şifreyi reddeder', () {
      expect(validateNewPassword(''), 'Şifre gerekli.');
      expect(validateNewPassword('Ab1'), 'Şifre en az 8 karakter olmalı.');
      expect(validateNewPassword('12345678'),
          'Şifre en az bir harf ve bir rakam içermeli.');
      expect(validateNewPassword('abcdefgh'),
          'Şifre en az bir harf ve bir rakam içermeli.');
    });
    test('geçerli şifreyi kabul eder', () {
      expect(validateNewPassword('abcdefg1'), isNull);
      expect(validateNewPassword('Şifre2026'), isNull);
    });
  });

  group('V-5 passwordStrength', () {
    test('zayıf', () {
      expect(passwordStrength('abc'), PasswordStrength.weak);
      expect(passwordStrength('abcdefgh'), PasswordStrength.weak); // yalnız uzunluk
    });
    test('orta', () {
      expect(passwordStrength('Abcdef12'), PasswordStrength.medium);
    });
    test('güçlü', () {
      expect(passwordStrength('Abcdef12!xyz'), PasswordStrength.strong);
    });
    test('etiketler', () {
      expect(PasswordStrength.weak.label, 'Zayıf');
      expect(PasswordStrength.medium.label, 'Orta');
      expect(PasswordStrength.strong.label, 'Güçlü');
    });
  });

  test('bilinmeyen rol en düşük yetki olan viewer olur', () {
    expect(UserRole.fromString('admin'), UserRole.admin);
    expect(UserRole.fromString('hacker'), UserRole.viewer);
    expect(UserRole.fromString(null), UserRole.viewer);
  });
}

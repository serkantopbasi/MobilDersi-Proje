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
  });

  group('validatePassword', () {
    test('6 karakterden kısa şifreyi reddeder', () {
      expect(validatePassword('12345'), isNotNull);
    });
    test('6+ karakteri kabul eder', () {
      expect(validatePassword('123456'), isNull);
    });
  });

  test('validateName boş adı reddeder', () {
    expect(validateName('  '), isNotNull);
    expect(validateName('Ali Veli'), isNull);
  });

  test('bilinmeyen rol en düşük yetki olan viewer olur', () {
    expect(UserRole.fromString('admin'), UserRole.admin);
    expect(UserRole.fromString('hacker'), UserRole.viewer);
    expect(UserRole.fromString(null), UserRole.viewer);
  });
}

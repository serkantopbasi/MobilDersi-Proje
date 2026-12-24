// Doğrulama ve normalizasyon işlevleri. Şartnameler:
// `docs/prompts/login-screen.md` §8, `docs/prompts/register-screen.md` §6.

final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
final _nameRe = RegExp(r"^\p{L}[\p{L} .'’-]*$", unicode: true);

// ---------------------------------------------------------------- Normalizasyon

/// Baştaki/sondaki boşluğu kırpar, art arda boşlukları teke indirir.
String normalizeName(String v) => v.trim().replaceAll(RegExp(r'\s+'), ' ');

/// Kırpar ve küçük harfe çevirir (Firebase e-postayı küçük harfe çevirir).
String normalizeEmail(String v) => v.trim().toLowerCase();

// ------------------------------------------------------------------ Doğrulama

String? validateName(String? v) {
  final name = normalizeName(v ?? '');
  if (name.isEmpty) return 'Ad soyad gerekli.';
  if (name.length < 2 || name.length > 60) {
    return 'Ad soyad 2–60 karakter olmalı.';
  }
  if (!_nameRe.hasMatch(name)) return 'Ad soyad yalnızca harf içermeli.';
  return null;
}

/// Boşluk, tire, parantez ve +90 önekini atıp `05XXXXXXXXX` biçimine getirir.
String normalizeMobile(String v) {
  var p = v.replaceAll(RegExp(r'[\s\-()]'), '');
  if (p.startsWith('+90')) p = '0${p.substring(3)}';
  if (p.length == 10 && p.startsWith('5')) p = '0$p';
  return p;
}

/// İsteğe bağlı cep telefonu.
String? validateMobile(String? v) {
  final p = normalizeMobile(v ?? '');
  if (p.isEmpty || RegExp(r'^05\d{9}$').hasMatch(p)) return null;
  return 'Geçerli bir cep numarası girin (05XX XXX XX XX).';
}

String? validateEmail(String? v) {
  if (v == null || v.trim().isEmpty) return 'E-posta gerekli.';
  final email = v.trim();
  if (email.length > 254 || !_emailRe.hasMatch(email)) {
    return 'Geçerli bir e-posta girin.';
  }
  return null;
}

/// Giriş için: eski hesaplar da girebilsin diye yalnızca 6 karakter ister.
String? validatePassword(String? v) {
  if (v == null || v.isEmpty) return 'Şifre gerekli.';
  return v.length < 6 ? 'Şifre en az 6 karakter olmalı.' : null;
}

/// Kayıt için: en az 8 karakter, en az bir harf ve bir rakam.
String? validateNewPassword(String? v) {
  if (v == null || v.isEmpty) return 'Şifre gerekli.';
  if (v.length < 8) return 'Şifre en az 8 karakter olmalı.';
  final hasLetter = RegExp(r'\p{L}', unicode: true).hasMatch(v);
  final hasDigit = RegExp(r'\d').hasMatch(v);
  if (!hasLetter || !hasDigit) {
    return 'Şifre en az bir harf ve bir rakam içermeli.';
  }
  return null;
}

// ---------------------------------------------------------------- Şifre gücü

enum PasswordStrength {
  weak('Zayıf'),
  medium('Orta'),
  strong('Güçlü');

  const PasswordStrength(this.label);
  final String label;
}

/// Öneri amaçlıdır, zorunlu kural değildir. Her koşul 1 puan:
/// uzunluk ≥ 8, uzunluk ≥ 12, büyük+küçük harf, rakam, sembol.
/// 0–2 Zayıf · 3 Orta · 4–5 Güçlü.
PasswordStrength passwordStrength(String v) {
  var points = 0;
  if (v.length >= 8) points++;
  if (v.length >= 12) points++;
  if (RegExp(r'\p{Ll}', unicode: true).hasMatch(v) &&
      RegExp(r'\p{Lu}', unicode: true).hasMatch(v)) {
    points++;
  }
  if (RegExp(r'\d').hasMatch(v)) points++;
  if (RegExp(r'[^\p{L}\d\s]', unicode: true).hasMatch(v)) points++;
  if (points >= 4) return PasswordStrength.strong;
  if (points == 3) return PasswordStrength.medium;
  return PasswordStrength.weak;
}

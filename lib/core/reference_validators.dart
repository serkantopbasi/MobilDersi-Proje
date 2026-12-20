import 'validators.dart';

// Referans veri doğrulayıcıları (docs/prompts/reference-data.md §5).

String? validateRefName(
  String? v, {
  int min = 2,
  int max = 40,
  String label = 'Ad',
}) {
  final s = normalizeName(v ?? '');
  if (s.isEmpty) return '$label gerekli.';
  if (s.length < min || s.length > max) {
    return '$label $min–$max karakter olmalı.';
  }
  return null;
}

String? validateAddress(String? v) {
  final s = normalizeName(v ?? '');
  if (s.isEmpty) return 'Adres gerekli.';
  if (s.length < 5 || s.length > 200) return 'Adres 5–200 karakter olmalı.';
  return null;
}

String? validateWorkingHours(String? v) {
  final s = normalizeName(v ?? '');
  return s.length > 100 ? 'Çalışma saatleri en çok 100 karakter olmalı.' : null;
}

final _phoneRe = RegExp(r'^[0-9 +()\-]+$');

/// İsteğe bağlı: boş geçerli; doluysa rakam/boşluk/+()- ve 7–20 karakter.
String? validatePhone(String? v) {
  final s = (v ?? '').trim();
  if (s.isEmpty) return null;
  if (!_phoneRe.hasMatch(s) || s.length < 7 || s.length > 20) {
    return 'Geçerli bir telefon girin (7–20 karakter).';
  }
  return null;
}

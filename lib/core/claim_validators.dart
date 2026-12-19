import 'sensitive_data.dart';
import 'validators.dart';

// Talep ve teslim doğrulayıcıları (docs/prompts/claims-handover.md §5).

/// Uygulama genelinde eşleşme önerisi eşiği (docs/02 §5.4).
const matchThreshold = 60;

/// Sahiplik kanıtı: 10–500 karakter, hassas veri yok.
String? validateEvidence(String? v) {
  final s = normalizeName(v ?? '');
  if (s.isEmpty) return 'Kanıt gerekli.';
  if (s.length < 10 || s.length > 500) return 'Kanıt 10–500 karakter olmalı.';
  if (containsSensitiveData(s)) return sensitiveDataMessage;
  return null;
}

/// Moderatör kararı gerekçesi: 3–300 karakter.
String? validateDecisionNote(String? v) {
  final s = normalizeName(v ?? '');
  if (s.isEmpty) return 'Gerekçe gerekli.';
  if (s.length < 3 || s.length > 300) return 'Gerekçe 3–300 karakter olmalı.';
  return null;
}

/// Bulanın notu: 1–300 karakter, hassas veri yok.
String? validateFinderNote(String? v) {
  final s = normalizeName(v ?? '');
  if (s.isEmpty) return 'Not gerekli.';
  if (s.length > 300) return 'Not en çok 300 karakter olmalı.';
  if (containsSensitiveData(s)) return sensitiveDataMessage;
  return null;
}

/// Teslim zamanı seçilmeli ve şimdiden sonra olmalı.
String? validateHandoverTime(DateTime? t, DateTime now) {
  if (t == null) return 'Teslim zamanı seçin.';
  if (!t.isAfter(now)) return 'Teslim zamanı gelecekte olmalı.';
  return null;
}

import 'sensitive_data.dart';
import 'validators.dart';

// İlan doğrulayıcıları (docs/prompts/items.md §5).

const itemValidityDays = 60;
const maxPendingItems = 5;

String? validateItemTitle(String? v) {
  final s = normalizeName(v ?? '');
  if (s.isEmpty) return 'Başlık gerekli.';
  if (s.length < 3 || s.length > 80) return 'Başlık 3–80 karakter olmalı.';
  return null;
}

String? validateItemDescription(String? v) {
  final s = normalizeName(v ?? '');
  if (s.isEmpty) return 'Açıklama gerekli.';
  if (s.length < 10 || s.length > 1000) {
    return 'Açıklama 10–1000 karakter olmalı.';
  }
  if (containsSensitiveData(s)) {
    return sensitiveDataMessage;
  }
  return null;
}

String? validateLocationNote(String? v) {
  final s = normalizeName(v ?? '');
  if (s.length > 200) return 'En çok 200 karakter olmalı.';
  if (containsSensitiveData(s)) {
    return sensitiveDataMessage;
  }
  return null;
}

/// Tarih gelecekte olamaz ve en çok 365 gün öncesi olabilir.
String? validateEventDate(DateTime? d, DateTime now) {
  if (d == null) return 'Tarih seçin.';
  final day = DateTime(d.year, d.month, d.day);
  final today = DateTime(now.year, now.month, now.day);
  if (day.isAfter(today)) return 'Tarih gelecekte olamaz.';
  if (day.isBefore(today.subtract(const Duration(days: 365)))) {
    return 'Tarih en çok 1 yıl öncesi olabilir.';
  }
  return null;
}

String? validateRejectionReason(String? v) {
  final s = normalizeName(v ?? '');
  if (s.isEmpty) return 'Gerekçe gerekli.';
  if (s.length < 3 || s.length > 300) return 'Gerekçe 3–300 karakter olmalı.';
  return null;
}

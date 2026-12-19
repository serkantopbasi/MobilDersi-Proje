import 'dart:math';

import '../models/item.dart';

/// Eşleşme puanı (docs/02 §5.4). Kategori aynı, ilçe aynı ve tarih farkı ≤ 14 gün
/// **koşuldur**; sağlanmazsa puan 0'dır.
/// Kategori 40 + ilçe 30 + mahalle 10 + tarih 0–20 + ortak kelime 0–10 (azami 110).
const matchMaxDateGapDays = 14;

int scoreMatch(Item lost, Item found) {
  if (lost.type != ItemType.lost || found.type != ItemType.found) return 0;
  if (lost.categoryId.isEmpty || lost.categoryId != found.categoryId) return 0;
  if (lost.districtId.isEmpty || lost.districtId != found.districtId) return 0;
  final gap = _gapDays(lost.eventDate, found.eventDate);
  if (gap > matchMaxDateGapDays) return 0;
  var score = 40 + 30;
  if (lost.neighborhoodId != null &&
      lost.neighborhoodId == found.neighborhoodId) {
    score += 10;
  }
  score += (20 * (1 - gap / matchMaxDateGapDays)).round();
  score += min(_sharedKeywords(lost, found), 5) * 2;
  return score;
}

/// Puanın hangi koşullardan geldiğini listeler (`reasons`).
List<String> matchReasons(Item lost, Item found) {
  if (scoreMatch(lost, found) == 0) return const [];
  return [
    'category',
    'district',
    if (lost.neighborhoodId != null &&
        lost.neighborhoodId == found.neighborhoodId)
      'neighborhood',
    'date',
    if (_sharedKeywords(lost, found) > 0) 'keywords',
  ];
}

/// Çeşitli nedenlerin Türkçe etiketi.
String matchReasonLabel(String r) => switch (r) {
      'category' => 'Aynı kategori',
      'district' => 'Aynı ilçe',
      'neighborhood' => 'Aynı mahalle',
      'date' => 'Yakın tarih',
      'keywords' => 'Ortak kelimeler',
      _ => r,
    };

int _gapDays(DateTime a, DateTime b) {
  final x = DateTime(a.year, a.month, a.day);
  final y = DateTime(b.year, b.month, b.day);
  return x.difference(y).inDays.abs();
}

int _sharedKeywords(Item a, Item b) {
  final set = a.keywords.toSet();
  return b.keywords.where(set.contains).length;
}

import 'turkish.dart';

final _splitter = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

/// Başlık ve açıklamadan arama/eşleşme için anahtar kelimeler üretir:
/// Türkçe küçük harf, ≥ 3 karakter, tekil, başlıktakiler önce, en çok [max].
List<String> buildKeywords(String title, String description, {int max = 30}) {
  final seen = <String>{};
  final out = <String>[];
  for (final text in [title, description]) {
    for (final w in trLower(text).split(_splitter)) {
      if (w.length >= 3 && seen.add(w)) {
        out.add(w);
        if (out.length == max) return out;
      }
    }
  }
  return out;
}

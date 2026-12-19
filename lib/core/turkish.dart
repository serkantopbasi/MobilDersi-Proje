// Türkçe büyük/küçük harf ve alfabe sırası yardımcıları.

/// `İ→i`, `I→ı` kurallarıyla küçültür (varsayılan `toLowerCase` bunu yapmaz).
String trLower(String s) =>
    s.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();

const _alphabet = 'abcçdefgğhıijklmnoöpqrsştuüvwxyz';

/// Türkçe alfabe sırasına göre karşılaştırır (ç, ğ, ı, ö, ş, ü doğru yerde).
int compareTr(String a, String b) {
  final x = trLower(a), y = trLower(b);
  final n = x.length < y.length ? x.length : y.length;
  for (var i = 0; i < n; i++) {
    final ia = _alphabet.indexOf(x[i]);
    final ib = _alphabet.indexOf(y[i]);
    final ka = ia >= 0 ? ia : 100 + x.codeUnitAt(i);
    final kb = ib >= 0 ? ib : 100 + y.codeUnitAt(i);
    if (ka != kb) return ka.compareTo(kb);
  }
  return x.length.compareTo(y.length);
}

/// Karşılaştırma için normalize eder: Türkçe küçültme + boşluk sadeleştirme.
String nameKey(String s) => trLower(s.trim().replaceAll(RegExp(r'\s+'), ' '));

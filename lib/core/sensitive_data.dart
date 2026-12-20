/// Kimlik, kart, IBAN ve telefon numaralarını yakalar (KVKK gözetimi; docs/02 §5.2).
/// Yalnızca istemci denetimidir; kurallar bunu zorlayamaz.
const sensitiveDataMessage =
    'Kimlik, kart, IBAN veya telefon numarası yazmayın.';

final _iban = RegExp(r'TR\s?\d{2}(?:\s?\d){22}', caseSensitive: false);

// Rakamlar arasında en çok iki ayırıcı (boşluk, tire, parantez) olabilir: "(0532) 123 45 67".
final _digitRun = RegExp(r'\d(?:[ \-()]{0,2}\d)*');

bool containsSensitiveData(String text) {
  if (_iban.hasMatch(text)) return true;
  for (final m in _digitRun.allMatches(text)) {
    final d = m.group(0)!.replaceAll(RegExp(r'[ \-()]'), '');
    final n = d.length;
    if (n == 11 && d.startsWith('0')) return true; // 05xx... cep/sabit telefon
    if (n == 11) return true; // T.C. kimlik numarası (0 ile başlamaz)
    if (n == 10 && d.startsWith('5'))
      return true; // başında 0 olmayan cep telefonu
    if (n == 12 && d.startsWith('90')) return true; // +90 ile telefon
    if (n >= 13 && n <= 19) return true; // kart numarası
  }
  return false;
}

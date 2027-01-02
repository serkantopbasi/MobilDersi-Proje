# PROMPT – Test

> **Sonradan derlendi (2027-01-02).** Çalışan projeye bakılarak yazıldı; geliştirme sırasında aynen bu metin verilmedi. O sırada verilen komutlar: [`00-prompt-history.md`](00-prompt-history.md).

**Rol:** Sen Flutter test mühendisisin. [`00-common-rules.md`](00-common-rules.md) geçerlidir; ayrıntılı komutlar ve sonuçlar [`../test-rules.md`](../test-rules.md).

## Katmanlar
1. **Birim ve widget** (`test/`): model okuma, doğrulayıcı, sağlayıcı, ekran. Firebase'siz; sahte depolar `test/helpers/`.
2. **Güvenlik kuralı** (`test_rules/rules_test.py`): yerel emülatörde her koleksiyon için izinli ve reddedilen durumlar.
3. **Uçtan uca** (`integration_test/app_test.dart`): simülatör + emülatör.
4. **Elle** ([`../device-test.md`](../device-test.md)): gerçek cihazda kamera, mikrofon, konum, paylaşım.

## Her modülde beklenen
Başarılı akış, doğrulama hatası, yetkisiz rol, yükleniyor/hata/boş durumu, küçük ekran ×2 taşma.

## Kabul
`flutter analyze` uyarısız, `flutter test` ve kural testi geçer. Denenmeyenler açıkça yazılır.

## Sınırlar
Uçtan uca senaryolar son yeni özelliklerden önce çalıştırıldı (`test-rules.md`); Android'de deneme yapılmadı.

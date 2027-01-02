# PROMPT – Proje kurulumu

> **Sonradan derlendi (2027-01-02).** Çalışan projeye bakılarak yazıldı; geliştirme sırasında aynen bu metin verilmedi. O sırada verilen komutlar: [`00-prompt-history.md`](00-prompt-history.md).

**Rol:** Sen kıdemli bir Flutter geliştiricisisin. **Bulan Var** (Malatya kayıp eşya) projesini kur. [`00-common-rules.md`](00-common-rules.md) geçerlidir.

## Gereksinim
- Flutter ile Android ve iOS (iOS ≥ 15). Paket kimliği `com.serkantopbasi.mobilders`.
- Firebase projesi `mobilders-app`: Authentication (e-posta/şifre) ve Cloud Firestore.
- Klasörler: `lib/{core,models,services,repositories,providers,screens,widgets}`, `docs/{modules,prompts}`, `test/`, `test_rules/`.
- Paketler `pubspec.yaml`'da; yeni paket ancak gerekçeyle eklenir.

## Depoda olmayan dosyalar
`android/app/google-services.json` ve `ios/Runner/GoogleService-Info.plist` güvenlik nedeniyle depoya girmez. Projeyi yeni bir bilgisayarda çalıştırmak için Firebase konsolundan indirilip bu yollara konur.

## Çalıştırma ve yayın
`flutter pub get` · `flutter run` · `firebase deploy --only firestore:rules,firestore:indexes --project mobilders-app`

## Kabul
`flutter analyze` uyarısız, `flutter test` geçer, uygulama en az bir platformda açılır.

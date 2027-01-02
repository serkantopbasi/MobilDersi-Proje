# Bulan Var

Malatya için kayıp ve bulunan eşya uygulaması (Flutter + Firebase). İlanlar moderatör onayıyla yayınlanır, eşleşmeler önerilir, teslim doğrulanarak kapatılır.

## Çalıştırma
Firebase yapılandırma dosyaları depoda yoktur: `android/app/google-services.json` ve `ios/Runner/GoogleService-Info.plist` Firebase konsolundan indirilip bu yollara konur.

```bash
flutter pub get
flutter run
```

## Test
```bash
flutter analyze
flutter test
```
Kural testi ve simülatör senaryoları (Java 21 ve Firebase CLI gerekir): `docs/test-rules.md`.

## Dokümanlar
`docs/01`…`06` genel tasarım, `docs/modules/` modül şartnameleri, `docs/prompts/` prompt metinleri ve süreç kayıtları, `docs/device-test.md` gerçek cihaz deneme listesi.

- Verilen komutların sıralı listesi: `docs/prompts/00-prompt-history.md`
- Ortak mimari ve kodlama kuralları: `docs/prompts/00-common-rules.md`

## Yayınlama
```bash
firebase deploy --only firestore:rules,firestore:indexes --project mobilders-app
```

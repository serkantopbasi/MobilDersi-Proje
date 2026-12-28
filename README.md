# Bulan Var

Malatya için kayıp ve bulunan eşya uygulaması (Flutter + Firebase). İlanlar moderatör onayıyla yayınlanır, eşleşmeler önerilir, teslim doğrulanarak kapatılır.

## Çalıştırma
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
`docs/01`…`06` genel tasarım, `docs/modules/` modül şartnameleri, `docs/prompts/` süreç kayıtları, `docs/device-test.md` gerçek cihaz deneme listesi.

## Yayınlama
```bash
firebase deploy --only firestore:rules,firestore:indexes --project mobilders-app
```

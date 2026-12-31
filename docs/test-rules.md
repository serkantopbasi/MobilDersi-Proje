# Kural testleri ve yerel uçtan uca deneme

Canlı projeye dokunmaz; her şey `127.0.0.1` üzerindeki emülatörlerde çalışır. Gerekenler: Firebase CLI, Java 21+, Firestore emülatörü (`firebase setup:emulators:firestore`).

## 1. Güvenlik kuralı testi
```bash
export JAVA_HOME=$(/usr/libexec/java_home -v 21) && export PATH=$JAVA_HOME/bin:$PATH && firebase emulators:exec --only firestore --project demo-bulanvar "python3 test_rules/rules_test.py"
```
`firestore.rules` her değiştiğinde yayından önce çalıştırılır. Yeni koleksiyon ya da kural eklenince senaryosu da eklenir. Dizinler sınanmaz.

## 2. Uygulamayı emülatörde deneme (iOS simülatörü)
1. `firebase emulators:start --only auth,firestore --project mobilders-app`
2. `python3 test_rules/seed_emulator.py` (deneme hesapları ve tanımlar; hesaplar betikte)
3. `flutter run --dart-define=USE_EMULATOR=true`

`USE_EMULATOR` verilmezse uygulama canlı projeye bağlanır. Daha önce canlı hesapla giriş yapılmış bir simülatör yerine temiz bir simülatör kullanın.

## Sonuçlar (2026-12-25)
- **Kural testi: 100/100.** İlk çalıştırmada `validGeo` hatası bulundu: `latlng` değerinde `g.latitude` yerine `g.latitude()` gerekir. Bu yüzden konumlu ilan ve canlı konum reddediliyordu. Düzeltildi ve canlıya yayınlandı (2026-12-25); canlıda denenmedi.
- **Uçtan uca (iPhone 17 simülatörü, emülatör):** giriş → konumlu bulunan ilanı → moderatör onayı → talep → talep onayı → telefon paylaşımı → teslim planı → canlı konum → iki taraf onayı → teslimi tamamlama. Son durum emülatörde doğrulandı (ilan `returned`, teslim `completed`, 3 günlük kaydı). Deneme hesaplarının telefonları profil ekranından değil doğrudan emülatöre yazıldı.
- **Denenmeyenler:** gerçek cihaz, Android, kayıt olma, fotoğraf, sesli/yazılı mesaj, şikayet, eşleşme, yönetim ve istatistik ekranları, ilan yenileme, sayfalama, tarih filtresi (bunların bir kısmı yalnız widget/kural testinde).

## 3. Aşama 7: simülatör testleri (`integration_test/app_test.dart`)
Gerçek uygulama ve gerçek depolar, yerel emülatöre karşı. Test her zaman `127.0.0.1`'e bağlanır.

| No | Senaryo |
|---|---|
| S-1 | Kayıt olma → `user` rolüyle profil |
| S-2 | Üç şikayet → `under_review` → moderatör kaldırır |
| S-3 | Moderatör onayı → eşleşme önerisi → sahibi görür → moderatör onaylar |
| S-4 | Onaylı talepte yazılı ve sesli mesaj, okundu |
| S-5 | Fotoğraf kaydetme ve ilan detayında gösterme |
| S-6 | Yönetim: engelleme, ayar, rol menüsü, işlem günlüğü, istatistik |
| S-7 | Süresi dolan ilanı yenileme |
| S-8 | Tarih filtresi ve 20'şerli gösterim |

Mikrofon kaydı ile kamera/galeri seçici sistem arayüzüdür; testte ses ve görsel baytları doğrudan verilir.

```bash
firebase emulators:exec --only auth,firestore --project mobilders-app "flutter test integration_test -d <simülatör-kimliği>"
```

### Sonuç (2026-12-25)
**8/8 senaryo geçti** (iPhone 17 simülatörü, iOS 26.2). Uygulama kodunda değişiklik gerekmedi; ilk iki çalıştırmadaki düşmeler test betiğinin kendi hatalarıydı (ekran dışındaki düğme, yayındaki ilana fotoğraf yazma, olmayan "Kaydet" düğmesi).

Bu testte **denenmeyenler:** mikrofonla kayıt ve ses çalma, kamera/galeri seçici, canlı bildirim görünümü, tanım (kategori/ilçe/mahalle) yönetimi ekranları, profil düzenleme formu, ilan reddi, teslim iptali, gerçek cihaz ve Android.

## 4. Aşama 8 (2026-12-25)
- Birim/widget: `test/favorites_paging_test.dart` (FV-1…FV-5, VS-1…VS-4); A-T10 güncellendi (moderatör günlüğü görür). Tüm paket 663 test.
- Kural testi: **112/112** (favoriler ve moderatör günlük okuması eklendi).
- Simülatör: **9/9** (S-9: favori ekleme ve listeleme, moderatörün günlüğü açması).
- Emülatör bileşik indeks istemez; İki yeni indeks yayınlandı; canlıda oturumsuz liste ve sayım sorguları çalıştı (2026-12-25). Favoriler ve moderatör günlüğü canlıda denenmedi.


## 5. Aşama 9 (2026-12-25)
- Tüm paket 663 test geçti; kural testi **113/113** (varsayılan teslim noktası yazımı eklendi).
- "Varsayılan verileri yükle" düğmesine ekrandan basılmadı; aynı işlem S-10 ile emülatörde sınandı.
- Mahalle yüklemesi: kural testi **114/114**; simülatörde **10/10** (S-10: yönetici varsayılan veriyi yükler, 719 mahalle ve 4 teslim noktası yazılır, ikinci yüklemede yinelenmez). Canlıda yüklenmedi.

## 6. Aşama 10 (2026-12-28)
- Analiz temiz, 663 birim testi ve 114 kural testi geçti. Simülatör senaryoları bu gün yeniden çalıştırılmadı.
- iOS yayın (release) sürümü iPhone 13’e kuruldu ve açıldı. Ekranlar cihazda elle **henüz denenmedi**: `device-test.md`. Android denenmedi.

## 7. Aşama 11 (2026-12-28)
- `test/item_remove_test.dart` (MD-T10…T14); tüm paket 669 test geçti, analiz temiz.
- Kural testi **124/124**. İlk çalıştırmada iki sorun bulundu ve düzeltildi: şikayetle kaldırma kuralı gerekçesiz kaldırmaya da izin veriyordu (artık `reportCount > 0` ister); yeni koşul zincirin sonunda Firestore'un 1000 ifade sınırına takılıyordu (başa alındı).
- Simülatörde ve cihazda denenmedi.
## 8. Aşama 12 (2026-12-28)
- `test/offline_test.dart` (CD-T1…T3, T5) ve `test/profile_test.dart` (CD-T4); tüm paket 674 test geçti, analiz temiz.
- Gerçek Firestore ile çevrimdışı davranış **denenmedi** (simülatör/cihaz). Elle deneme: `device-test.md`.
## 9. Aşama 13 (2026-12-28)
- `test/chat_report_test.dart` (MD-T15…T19); tüm paket 679 test geçti, analiz temiz.
- Kural testi **148/148** (sohbet şikayeti, moderatör erişiminin açılıp kapanması, konuşma listesi sorgusu).
- Simülatörde ve cihazda denenmedi.

## 10. Aşama 14 (2026-12-30)
- `test/privacy_test.dart` (KV-T1…T3); tüm paket 683 test geçti, analiz temiz.
- Kural testi **162/162** (ilan konumunun yayından kalkınca silinmesi, canlı konum okuma/silme; teslim kapanışı testleri artık gerçek uygulamanın yazdığı silmeleri de içerir).
- Simülatörde ve cihazda denenmedi.

## 11. Aşama 16–20 (2026-12-31)
- AD-T1…T3, TK-1…TK-3, KA-T1…T4, PY-T1…T2, HR-T1; tüm paket 698 test geçti, analiz temiz.
- Kural testi **189/189**.
- Simülatörde ve cihazda denenmedi.

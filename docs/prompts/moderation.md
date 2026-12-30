# Prompt: moderation

## İstek (2026-12-23)
Kullanıcı: "Yayınla ve geç" (sonraki modül moderasyon).

## MD-1 komutu
`docs/modules/moderation.md` §2–3: model → depo (işlemle sayaç) → sağlayıcı → kurallar → şikayet formu, kuyruk sekmesi → testler. Yeni paket yok; kural yayını ayrı onayla.

## Süreç kaydı
| Tarih | Kayıt |
|---|---|
| 2026-12-23 | Şartname yazıldı; kod bundan sonra. |
| 2026-12-23 | **MD-1 kodu:** `Report` modeli, `ReportRepository` (işlemle sayaç), `ReportsProvider`, şikayet formu, Moderasyon'da "Şikayetler" sekmesi, "İlanın kaldırıldı" bildirimi, `reports` kuralları; `under_review` ilanlar ekibe akar. |
| 2026-12-23 | **Test:** `test/moderation_test.dart` (MD-T1…T7). Testlerin bulduğu: detayda "Açıklama" başlığı ×2 yazıda taşıyordu (önceden vardı), art arda bilgi mesajı sıraya giriyordu; ikisi de düzeltildi. Kurallar yalnız derlendi (`--dry-run`), emülatörde denenmedi. |
| 2026-12-23 | **MD-1 kuralı yayınlandı:** kullanıcı onayıyla (`reports`, sayaç ve karar kuralları); canlıda şikayet denenmedi. |
| 2026-12-23 | **MD-2 (kullanıcı: "Ekranları yenile"):** ortak `ReviewCard`; talep, eşleşme, teslim, şikayet sekmeleri ve teslim planı yenilendi; teslim noktası adresi/saati/telefonu gösteriliyor. Metin, akış ve yetki değişmedi. |
| 2026-12-23 | **Test:** `test/review_design_test.dart` (MD-T8, T9). T9'un bulduğu: küçük ekranda ×2 yazıda durum rozeti ve teslim ekranındaki "Canlı konum" başlığı taşıyordu → esnek yapıldı. |
| 2026-12-28 | **MD-3 (kullanıcı: "Do step 11, then stop: Moderatör yayındaki ilanı gerekçeyle kaldırabilsin"):** komut: `modules/moderation.md` §5 → kural → depo → sağlayıcı → detay ekranı → testler → üst dokümanlar. |
| 2026-12-28 | **MD-3 kuralı yayınlandı:** kullanıcı onayıyla ("Yayınla"), `firebase deploy --only firestore:rules --project mobilders-app`; derleme hatasız. Canlıda kaldırma henüz denenmedi. |
| 2026-12-28 | **MD-4 (kullanıcı: "Do step 13…"; seçim: "Sohbet şikayeti ekle"):** komut: `modules/moderation.md` §6 → kural → depo → sağlayıcı → sohbet ve moderasyon ekranları → testler → üst dokümanlar. |
| 2026-12-30 | **MD-4 kuralı yayınlandı:** kullanıcı onayıyla ("Yayınla"), `firebase deploy --only firestore:rules --project mobilders-app`; derleme hatasız. Canlıda sohbet şikayeti henüz denenmedi. |

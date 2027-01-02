# Prompt: moderation

## İstek (2026-12-23)
Kullanıcı: "Yayınla ve geç" (sonraki modül moderasyon).

## MD-1 komutu
`docs/modules/moderation.md` §2–3: model → depo (işlemle sayaç) → sağlayıcı → kurallar → şikayet formu, kuyruk sekmesi → testler. Yeni paket yok; kural yayını ayrı onayla.

## Prompt metni

> **Sonradan derlendi (2027-01-02).** Bu metin, modül şartnamesi ve çalışan koda bakılarak yazıldı; geliştirme sırasında aynen bu metin verilmedi. O sırada verilen komutlar: [`00-prompt-history.md`](00-prompt-history.md).

**Rol:** Sen kıdemli bir Flutter/Firebase geliştiricisisin. **Bulan Var** uygulamasının `moderation` modülünü yaz. Önce [`00-common-rules.md`](00-common-rules.md) kurallarını ve [`../modules/moderation.md`](../modules/moderation.md) şartnamesini uygula.

### 1. Amaç ve kapsam
Uygunsuz ilan ve sohbetler şikayet edilebilsin, moderatör karar versin (`02` US-17, 32, 43, 45, §5.5).

### 2. Veri modeli ve koleksiyonlar
`reports/{itemId}_{uid}`, `chat_reports/{claimId}_{uid}`, `items.reportCount/status/rejectionReason`, `conversations.reported`, `audit_logs`.

### 3. Ekranlar ve davranış
İlan detayında "Şikayet et" ve moderatöre "Yayından kaldır"; sohbette bayrak düğmesi ve görünürlük uyarılı form; Moderasyon ekranında bekleyen ilan, talep, eşleşme, teslim, şikayet sekmeleri; salt okunur sohbet inceleme.

### 4. İşlemler ve iş kuralları
Kişi başı bir şikayet; kendi ilanı şikayet edilemez. Eşik (varsayılan 3) dolunca ilan `under_review`. Kaldırma gerekçesi 3–300 karakter, sahibine gösterilir, geri alınamaz. Sohbet yalnız şikayet açıkken okunur; katılımcı olan moderatör sonuçlandıramaz.

### 5. Backend iletişimi
`ReportRepository`, `ChatReportRepository`, `ItemRepository` → sağlayıcılar; sayaç ve şikayet aynı işlemde, karar ve günlük aynı toplu işlemde.

### 6. Kimlik ve yetki
Şikayet: engelsiz `user/moderator/admin`. Karar: engelsiz `moderator/admin`. Hepsi `firestore.rules`'ta zorunlu.

### 7. Hata yönetimi ve doğrulama
Açıklama ≤ 300, kimlik/telefon/IBAN reddedilir; tekrar şikayet iletisi; kuyrukta yükleniyor/hata/boş durumları.

### 8. Diğer modüllerle ilişki
İlanlar, mesajlaşma, bildirimler, yönetim (ayar ve günlük).

### 9. Beklenen testler
MD-T1…T19 (`moderation_test`, `item_remove_test`, `chat_report_test`, `review_design_test`) · kural testleri.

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
| 2027-01-02 | **Kullanıcı: "PDD eksiklerini tamamla".** Prompt metni sonradan derlenip eklendi; kod değişmedi. |

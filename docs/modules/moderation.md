# Modül: moderation

> Durum (2026-12-28): **Kodlandı; kurallar yayında, şikayet akışı simülatörde denendi; gerçek cihazda denenmedi.** Gereksinim: US-17, US-43; iş kuralı `02` §5.5 (3 farklı şikayet → `under_review`). Veri: `04` §3.16.

## 1. Aşamalar
| Adım | İçerik | Durum |
|---|---|---|
| MD-1 | İlanı şikayet et + moderatör şikayet kuyruğu | ✔ kod + test |
| MD-2 | Moderasyon ekranlarının ve teslim planının görsel yenilemesi | ✔ kod + test (cihazda denenmedi) |
| MD-3 | Moderatörün yayındaki ilanı gerekçeyle kaldırması — §5 | ✔ kod + test |
| MD-4 | Sohbet şikayeti ve moderatörün şikayet edilen sohbeti incelemesi — §6 | ✔ kod + test, kural yayınlandı |

## 2. MD-1
- **Kim:** `user/moderator/admin`, engelsiz, ilanın sahibi değil; yalnız `active` ilan. `viewer` ve misafir göremez.
- **Bir kez:** belge kimliği `{itemId}_{uid}`.
- **Form:** sebep (spam, sahte, uygunsuz, kişisel veri, diğer) + isteğe bağlı açıklama (≤ 300, kimlik/telefon/IBAN reddedilir).
- **Sayaç:** şikayet ile `items.reportCount + 1` aynı işlemde; 3'e ulaşınca ilan `under_review` (yayından kalkar).
- **Moderatör:** Moderasyon'da "Şikayetler" sekmesi, ilana göre gruplu. **İlanı kaldır** → ilan `removed`, şikayetler `upheld`. **Reddet** → ilan `active`, `reportCount = 0`, şikayetler `dismissed`.
- **Sahibe bildirim:** `removed` ilan bildirim listesinde "İlanın kaldırıldı".
- **Sınırlar:** 3 hesapla kötüye kullanım mümkündür (moderatör geri açar). Sohbet şikayeti ayrı: §6.

## 3. Test
MD-T1 model · MD-T2 gönderim ve tekrar engeli · MD-T3 detayda "Şikayet et" görünürlüğü · MD-T4 form doğrulama · MD-T5 kuyruk gruplama, kaldır/reddet · MD-T6 bildirim · MD-T7 taşma.

## 4. MD-2: Moderasyon ve teslim planı görünümü
Yalnız görünüm; akış, metin ve yetki değişmez. Yeni paket yok.
- **Ortak inceleme kartı:** renkli ikon + başlık + alt bilgi, gövde, altta eylemler; kartlar sırayla gelir. Talep, eşleşme, teslim ve şikayet sekmeleri aynı kartı kullanır; bekleyen ilan listesi de sırayla gelir.
- **Kanıt ve not:** hafif zeminli kutu.
- **Teslim planı:** renkli başlık kartı (eşya adı + durum), bağlantı çizgili üç adım, "Plan" ve "Teslim onayları" bölüm kartları.
- **Konum:** seçili/kayıtlı teslim noktasının adresi, çalışma saati ve telefonu (yalnız kayıtlı veri).
- **Test:** MD-T8 nokta bilgisi görünür; MD-T9 küçük ekran ×2 taşma yok.

## 5. MD-3: Gerekçeyle yayından kaldırma (`02` §5.1 `active → removed`)
- **Kim:** engelsiz moderatör veya yönetici; başkasının `active` ilanında (süresi dolmuş olsa da). Kendi ilanında "İlanı kapat" kullanılır.
- **Nerede:** ilan detayında "Yayından kaldır" → gerekçe penceresi (3–300 karakter, zorunlu; ilan sahibine gösterilir).
- **Veri:** `status = removed`, `rejectionReason` (kaldırma gerekçesi aynı alanda), `reviewedBy`, `updatedAt`; aynı toplu işlemde `audit_logs` kaydı `item.remove` (`title`, `status`, `note`).
- **Sahip:** bildirimde "İlanın kaldırıldı · gerekçe"; detayda ve İlanlarım kartında gerekçe. Kaldırılan ilan düzenlenemez ve yeniden gönderilemez.
- **Geri alma yok.**
- **Sınırlar:** ilana bağlı bekleyen talepler ve önerilen eşleşmeler kendiliğinden kapanmaz (yayında olmayan ilanda onaylanamaz; moderatör reddeder). Açık şikayetler kuyrukta kalır, oradan sonuçlandırılır. Şikayet kuyruğundan kaldırma (MD-1) gerekçe istemez; kurallar gerekçesiz kaldırmayı yalnız şikayet edilmiş ilanda (`reportCount > 0`) kabul eder.
- **Test:** MD-T10 sağlayıcı (gerekçe doğrulama ve temizleme) · MD-T11 düğmenin görünürlüğü · MD-T12 pencere ve kaldırma · MD-T13 sahibe gerekçe (detay, kart, bildirim) · MD-T14 küçük ekran ×2 taşma yok · kural testi (`test_rules/`).
## 6. MD-4: Sohbet şikayeti (`02` US-32, US-45)
- **Kim şikayet eder:** sohbetin iki katılımcısından biri, engelsiz. Kişi başı bir kez.
- **Nerede:** sohbet ekranının üst çubuğunda bayrak düğmesi (konuşma başladıktan sonra). Form: sebep (hakaret/taciz, dolandırıcılık şüphesi, kişisel veri, diğer) + isteğe bağlı açıklama (≤ 300). Formda açıkça yazar: **moderatör bu sohbetin tüm yazılı ve sesli mesajlarını görebilir.**
- **Veri:** `chat_reports/{claimId}_{uid}` ve aynı işlemde `conversations.reported = true`.
- **Moderatör erişimi:** yalnız `reported == true` iken, salt okuma. Liste sorgusuyla sohbet taranamaz.
- **İnceleme:** Moderasyon "Şikayetler" sekmesinde sohbete göre gruplu kart → "Sohbeti incele" (katılımcı adları ve rolleri, mesajlar, sesler) → "Sonuçlandır" (zorunlu karar notu 3–300). Açık şikayetler `closed`, `reported = false`, günlüğe `chat_report.close`.
- **Yaptırım:** hesap engelleme yöneticidedir (Kullanıcılar ekranı); moderatör notla bildirir.
- **Kendi sohbeti:** katılımcısı olduğu şikayeti moderatör sonuçlandıramaz.
- **Sınırlar:** sonuçlandırma sırasında gelen ikinci şikayet kartta açık kalır ama sohbet okunamaz; kartı yeniden sonuçlandırmak yeter. Şikayet edilen tarafa bildirim gitmez.
- **Test:** MD-T15 gönderim, tekrar engeli, doğrulama · MD-T16 sohbette bayrak ve uyarılı form · MD-T17 kuyruk, sonuçlandırma · MD-T18 inceleme ekranı salt okunur · MD-T19 küçük ekran ×2 · kural testleri (`test_rules/`).

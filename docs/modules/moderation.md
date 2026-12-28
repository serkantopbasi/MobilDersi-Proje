# Modül: moderation

> Durum (2026-12-28): **Kodlandı; kurallar yayında, şikayet akışı simülatörde denendi; gerçek cihazda denenmedi.** Gereksinim: US-17, US-43; iş kuralı `02` §5.5 (3 farklı şikayet → `under_review`). Veri: `04` §3.16.

## 1. Aşamalar
| Adım | İçerik | Durum |
|---|---|---|
| MD-1 | İlanı şikayet et + moderatör şikayet kuyruğu | ✔ kod + test |
| MD-2 | Moderasyon ekranlarının ve teslim planının görsel yenilemesi | ✔ kod + test (cihazda denenmedi) |

## 2. MD-1
- **Kim:** `user/moderator/admin`, engelsiz, ilanın sahibi değil; yalnız `active` ilan. `viewer` ve misafir göremez.
- **Bir kez:** belge kimliği `{itemId}_{uid}`.
- **Form:** sebep (spam, sahte, uygunsuz, kişisel veri, diğer) + isteğe bağlı açıklama (≤ 300, kimlik/telefon/IBAN reddedilir).
- **Sayaç:** şikayet ile `items.reportCount + 1` aynı işlemde; 3'e ulaşınca ilan `under_review` (yayından kalkar).
- **Moderatör:** Moderasyon'da "Şikayetler" sekmesi, ilana göre gruplu. **İlanı kaldır** → ilan `removed`, şikayetler `upheld`. **Reddet** → ilan `active`, `reportCount = 0`, şikayetler `dismissed`.
- **Sahibe bildirim:** `removed` ilan bildirim listesinde "İlanın kaldırıldı".
- **Sınırlar:** 3 hesapla kötüye kullanım mümkündür (moderatör geri açar). Mesaj şikayeti ve moderatörün sohbete erişimi bu adımda yok.

## 3. Test
MD-T1 model · MD-T2 gönderim ve tekrar engeli · MD-T3 detayda "Şikayet et" görünürlüğü · MD-T4 form doğrulama · MD-T5 kuyruk gruplama, kaldır/reddet · MD-T6 bildirim · MD-T7 taşma.

## 4. MD-2: Moderasyon ve teslim planı görünümü
Yalnız görünüm; akış, metin ve yetki değişmez. Yeni paket yok.
- **Ortak inceleme kartı:** renkli ikon + başlık + alt bilgi, gövde, altta eylemler; kartlar sırayla gelir. Talep, eşleşme, teslim ve şikayet sekmeleri aynı kartı kullanır; bekleyen ilan listesi de sırayla gelir.
- **Kanıt ve not:** hafif zeminli kutu.
- **Teslim planı:** renkli başlık kartı (eşya adı + durum), bağlantı çizgili üç adım, "Plan" ve "Teslim onayları" bölüm kartları.
- **Konum:** seçili/kayıtlı teslim noktasının adresi, çalışma saati ve telefonu (yalnız kayıtlı veri).
- **Test:** MD-T8 nokta bilgisi görünür; MD-T9 küçük ekran ×2 taşma yok.

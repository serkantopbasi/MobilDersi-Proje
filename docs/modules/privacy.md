# Modül: privacy (KVKK aydınlatma ve konum saklama süresi)

> Durum (2026-12-30): **kod + test; kural yayınlandı; simülatörde ve cihazda denenmedi.** Gereksinim: `02` US-06, §5.6. Prompt: [`docs/prompts/privacy.md`](../prompts/privacy.md).

## 1. Aydınlatma metni (US-06)
- **Ekran:** "KVKK Aydınlatma Metni"; kayıt ekranından (giriş yapmadan) ve Profil'den açılır.
- **İçerik:** veri sorumlusu, işlenen veriler, amaç ve hukuki sebep, kimlerin gördüğü, saklandığı yer, saklama süreleri, KVKK m.11 hakları ve başvuru yolu.
- **Onay kutusu yok:** aydınlatma bilgilendirmedir, rıza yerine geçmez. Konum için rıza, kullanıcının düğmeye basması (ilan konumu) ve canlı paylaşımdaki onay penceresidir.
- **Metin kodda:** `lib/core/privacy_notice.dart`. Uygulamanın davranışı değişirse metin de güncellenir.

## 2. Konum saklama süresi
Sunucuda zamanlanmış iş olmadığından (Cloud Functions yok) süreler **olaya bağlıdır**.

| Veri | Ne zaman silinir | Kim siler |
|---|---|---|
| Canlı konum (`handovers/{id}/live_locations/{uid}`) | Paylaşım durdurulunca / ekran kapanınca | paylaşan |
| — artakalan belge (uygulama kapandı, bağlantı koptu) | Süresi dolunca (≤ 60 dk) karşı taraf okuyamaz; teslim ekranı yeniden açılınca silinir | paylaşan veya karşı taraf |
| — teslim kapanınca | Tamamlama/iptal ile aynı işlemde | moderatör |
| İlan konumu (`items.location`) | İlan yayından kalkınca: sahibi kapatır, teslim tamamlanır, moderatör kaldırır | işlemi yapan |

- Süresi dolan (yenilenebilir) ve onay bekleyen/reddedilen ilanda konum durur; sahibi düzenleyip kaldırabilir.

## 3. Sınırlar
- Bu değişiklikten **önce** kapanmış ilanların konumu silinmez (istemci kuralı izin vermez).
- Konum alanını silmek **istemcinin** işidir; kural silmeye izin verir ama zorlamaz (eski sürümler çalışmaya devam etsin).
- Canlı konum belgesi teslim açık kaldıkça ve ekran yeniden açılmadıkça sunucuda durabilir; süresi dolduysa karşı taraf okuyamaz.
- Hesap silme: `modules/account.md` (geçmiş talep, teslim ve mesaj kayıtları kalır).
- Metin ders projesi taslağıdır; hukukçu incelemesinden geçmemiştir.

## 4. Test
KV-T1 metin bölümleri ve erişim (kayıt, profil) · KV-T2 küçük ekran ×2 taşma yok · KV-T3 ekran açılınca artakalan konum temizliği · KV-T4 kural testi (okuma, silme, konumun ilanla birlikte kalkması).

## 5. Veri, yetki ve ilişkiler
- **Veri:** yeni koleksiyon yok; `items.location` ve `handovers/{id}/live_locations/{uid}` silinir.
- **Yetki:** metni herkes (girişsiz) okur. Konum silme yetkileri §2 tablosundaki gibidir ve kurallarda tanımlıdır.
- **Hata:** konum silme durum değişikliğiyle aynı yazmadadır; yazma başarısızsa işlem de gerçekleşmez.
- **İlişkiler:** kimlik (kayıt), `profile-settings`, `items`, `location`, `claims-handover`, `account`.

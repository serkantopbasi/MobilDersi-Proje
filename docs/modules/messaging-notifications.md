# Modül: messaging-notifications

> Durum (2026-12-23): **M-1 (yazılı mesajlaşma) kodlandı ve otomatik testlerden geçti; kurallar 2026-12-23'te `mobilders-app`'e yayınlandı (emülatörde denenmedi), cihazda denenmedi.** Gereksinim: US-25, US-26, US-27, US-30. Ekranlar: S-17, S-18. Veri: `04` §3.12–3.14.

## 1. Aşamalar
| Adım | İçerik | Durum |
|---|---|---|
| M-1 | Talebe bağlı yazılı sohbet + konuşma listesi (okunmamış, gönderildi/okundu, gün ayırıcı, yeniden dene) | ✔ kod + test |
| M-2 | Uygulama içi bildirim listesi (US-30) — §7 | ✔ kod + test (kural yayınlandı) |
| M-3 | Sesli mesaj (US-26) — §8 | ✔ kod + test, kural yayında (cihazda denenmedi) |

## 2. M-1 kararları
- **K-M1 Ne zaman yazışılır:** yalnız **onaylanmış** talepte. Onaydan önce sohbet açılırsa talep eden, bulandan kanıt olacak ayrıntıyı öğrenebilir.
- **K-M2 Salt okunur:** teslim `completed`/`cancelled` olunca veya talep `approved` değilse yazılamaz; geçmiş okunur. `isArchived` alanı tutulmaz, durum talep/teslimden türetilir (kural da aynı yerden bakar).
- **K-M3 Okundu:** mesaj başına `readBy` yerine konuşmada `readAt.{uid}` zamanı; mesaj zamanı ≤ karşı tarafın `readAt`'i ise "Okundu". Mesajlar hiç güncellenmez.
- **K-M4 Gizlilik:** yalnız iki taraf okur; moderatör erişimi yok (şikayet modülüyle ayrıca ele alınır). Kimlik/kart/IBAN/telefon içeren metin istemcide reddedilir.

## 3. Veri
`conversations/{claimId}`: `claimId, itemId, itemTitle, participantIds [bulan, talep eden], lastMessage (≤120), lastMessageAt, lastSenderId, unreadCount{uid:int}, readAt{uid:ts}, createdAt`. İlk mesajla birlikte oluşur.
`conversations/{claimId}/messages/{id}`: `senderId, type:'text', text (1–1000), createdAt`. Güncelleme/silme yok.

## 4. Ekranlar
- **S-17 Mesajlar:** konuşmalar, en yeni önce; başlık (eşya), son mesaj, saat, okunmamış rozeti. Yükleniyor / hata+"Yeniden dene" / boş.
- **S-18 Sohbet:** balonlar (benim sağda), gün ayırıcı (Bugün/Dün/tarih), kendi mesajımda Gönderiliyor/Gönderildi/Okundu, başarısızsa "Yeniden dene"; salt okunurken yazma alanı yerine açıklama.
- **Girişler:** onaylı talep kartında "Mesaj"; Profil ve Bildirimler'de "Mesajlar". `viewer` ve misafirde yok.

## 5. Test senaryoları
MS-1 model okuma/bozuk veri · MS-2 liste sıralama ve okunmamış toplamı · MS-3 boş/hata · MS-4 gönderme (kırpma, boş gönderilmez) · MS-5 hassas veri reddi · MS-6 başarısız mesaj ve yeniden dene · MS-7 okundu/gönderildi durumu · MS-8 salt okunur (teslim tamamlandı) · MS-9 okundu işaretleme · MS-10 talep kartı "Mesaj" yalnız onaylıda · MS-11 taşma yok.

## 6. Doğrulanmayanlar
Kurallar yayınlandı ama emülatörde denenmedi; cihazda gözle denenmedi.

## 7. M-2 — Uygulama içi bildirimler
- **K-M5 Türetilmiş bildirim:** `04` §3.14'teki `notifications` koleksiyonu **yazılmaz**. Bildirimler, kullanıcının zaten okuyabildiği kayıtlardan (kendi ilanları, talepler, eşleşmeler, teslimler, okunmamış konuşmalar) istemcide üretilir. Gerekçe: Cloud Functions yok; başka kullanıcıya istemciden bildirim yazmak sahte/istenmeyen bildirime açık ve her tür için ayrı kural ister.
- **Sınır:** geçmiş tutulmaz; bir kayıt yeni duruma geçince önceki bildirimi kalkar. Push yok (US-31 kapsam dışı).
- **Okundu:** `notification_state/{uid}` = `{readIds (≤500), updatedAt}`; yalnız sahibi okur/yazar. Kimlik `tür:kayıt:durum` olduğundan durum değişince yeniden okunmamış olur.
- **Türler:** ilan yayınlandı/reddedildi (gerekçeli) · gelen talep · talep onaylandı/reddedildi · eşleşme önerisi · teslim planlandı/tamamlandı/iptal · okunmamış mesaj.
- **Ekran (S-08):** yeni üstte; okunmamış kalın ve noktalı; dokununca okundu + ilgili ekran; "Tümünü okundu işaretle"; yükleniyor/boş. Alt çubukta Bildirimler sekmesinde okunmamış sayısı.
- `ComingSoonScreen` kaldırılır (tek kullanım yeriydi).
- **Test:** MS-20 üretim kuralları ve sıralama · MS-21 okundu yazımı ve budama · MS-22 ekran (boş, okunmamış, dokunma, tümünü okundu) · MS-23 rozet · MS-24 taşma yok.

## 8. M-3 — Sesli mesaj
- **Paketler (kullanıcı onayı 2026-12-23):** `record` (kayıt), `audioplayers` (çalma). İzin: Android `RECORD_AUDIO`, iOS `NSMicrophoneUsageDescription`.
- **K-M6 Depolama:** Storage kapalı → mesaj belgesinde base64 (`inlineAudio`). AAC-LC, tek kanal, 16 kHz, 32 kbps; ≤ 60 sn ≈ 240 KB (kural sınırı 450 000 karakter).
- **Alanlar:** `type:'voice', inlineAudio, durationSec (1–60)`; `text` yok. Liste önizlemesi "🎤 Sesli mesaj".
- **Kayıt:** metin alanı boşken mikrofon düğmesi; **basılı tut** → kayıt, bırak → gönder, **sola kaydır** → iptal; sayaç; 60 sn'de kendiliğinden gönderilir; 1 sn'den kısa atılır; kısa dokunuşta "Kaydetmek için basılı tut". İzin reddinde açıklayıcı mesaj. Kayıt sırasında "Sesli mesajlar şikayet halinde moderatörce incelenebilir." uyarısı.
- **Çalma:** balonda oynat/durdur ve süre; aynı anda tek ses.
- **Sınır:** ses içeriği hassas veri için denetlenemez.
- **Test:** MS-30 model · MS-31 sağlayıcı gönder/yeniden dene · MS-32 basılı tut-bırak gönderir, sola kaydır iptal, kısa kayıt atılır · MS-33 izin reddi · MS-34 60 sn sınırı · MS-35 oynat/durdur · MS-36 taşma yok.

## 9. Sohbet tasarımı (kullanıcı isteği 2026-12-23: main_app DM tasarımı örnek)
Kaynak: kullanıcının `online_game_app/main_app` projesindeki DM ekranları. **Tasarım dili alınır, kod kopyalanmaz**; renkler Bulan Var'ın açık teal temasına uyarlanır, yeni paket yok.
1. **Başlık:** avatar (baş harf) + karşı taraf adı (bulansam talep edenin adı, değilsem "İlan sahibi") + altında eşya adı; yazı ölçeği başlıkta sınırlı.
2. **Zemin:** yumuşak teal geçiş + soluk noktalı desen.
3. **Balon:** yarıçap 20, gönderen tarafın alt köşesi sivri (yalnız grubun son balonunda); benimki teal gradyan/beyaz yazı, karşınınki beyaz/gölgeli; saat balon içinde; okundu **ikonla** (saat = gönderiliyor, tek tik = gönderildi, çift tik = okundu; ekran okuyucu etiketli). Aynı kişinin 5 dk içindeki mesajları sık dizilir.
4. **Ayırıcılar:** gün hapı; açılışta okunmamışlardan önce "Yeni mesajlar" çizgisi.
5. **Aşağı in düğmesi:** yukarı kaydırılınca. **Uzun basış:** yazılı mesajı kopyala.
6. **Yazma alanı:** hap biçimli kutu + yuvarlak düğme; mikrofon ↔ gönder yumuşak geçiş; kayıt hapın içinde.
7. **Ses balonu:** yuvarlak oynat düğmesi + dalga çubukları + süre.
8. **Mesaj listesi:** arama hapı, "Tümü / Okunmamış" çipleri, avatarlı yuvarlak kartlar, saat/Dün/tarih, okunmamış hapı.
9. **Test:** MS-40…MS-45 (ayırıcı, kopyalama, aşağı in, arama/filtre, başlık adı, taşma).

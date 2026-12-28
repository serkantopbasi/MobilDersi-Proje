# Modül: profile-settings

> Durum (2026-12-28): **Kodlandı; kurallar yayında, telefon paylaşımı simülatörde denendi; canlıda denenmedi.** Gereksinim: US-04. Veri: `04` §3.1.

## 1. Aşamalar
| Adım | İçerik | Durum |
|---|---|---|
| P-1 | Profili görme ve düzenleme (ad, ilçe, telefon, paylaşım tercihi) | ✔ kod + test |
| P-2 | Teslimde telefonu karşı tarafa gösterme (§4) | ✔ kod + test (kural yayınlandı) |

## 2. P-1
- **Kim:** `user/moderator/admin`, engelsiz, yalnız kendi profili. `viewer` yalnız okur.
- **Alanlar:** ad soyad (2–60), ilçe (isteğe bağlı), cep telefonu (isteğe bağlı, `05XXXXXXXXX`; boşluk, tire, `+90` sadeleştirilir), "Teslimde telefonumu paylaş" (varsayılan kapalı; telefon yoksa hep kapalı).
- **Etki:** profildeki ilçe yeni ilan formunda hazır seçili gelir, değiştirilebilir.
- **Gizlilik:** telefonu yalnız sahibi ve (kullanıcı belgesini okuyabildikleri için) moderatör/yönetici okuyabilir. Teslimin diğer tarafına yalnız §4'teki paylaşımla gösterilir.
- **Sınır:** ad değişince eski talep ve konuşmalardaki ad güncellenmez.

## 3. Test
P-T1 telefon doğrulama · P-T2 form kaydetme · P-T3 hata iletisi · P-T4 düğme görünürlüğü · P-T5 küçük ekran ×2 taşma yok.

## 4. P-2: Teslimde telefon paylaşımı
Gereksinim: `02` §5.2 ("telefon yalnızca profil izniyle ve onaylı süreçte paylaşılır"). Ekran: S-16.

- **Neden ayrı belge:** `users/{uid}` yalnız sahibine ve ekibe açıktır; kural tek alanı açamaz. Karşı tarafa profili açmak e-postayı da sızdırırdı.
- **Veri:** `handovers/{id}/contacts/{uid}` = `{phone, updatedAt}`.
- **İki aşamalı izin:** profilde "Teslimde telefonumu paylaş" açık **ve** teslim ekranında "Telefonumu paylaş" düğmesine basılmış olmalı. Kendiliğinden yazılmaz.
- **Yazma:** yalnız katılımcı, yalnız kendi belgesi, teslim `planning/scheduled`, engelsiz; `phone` profildeki numaraya eşit ve `phoneVisible` açık olmalı (kuralda).
- **Okuma:** kendi belgesi her zaman; karşı tarafınki yalnız teslim açıkken **ve** sahibinin profili hâlâ izinli ve numara aynı. Moderatör/yönetici okuyamaz (profil üzerinden zaten görebilir).
- **Geri alma:** "Paylaşımı durdur" belgeyi siler; profil anahtarını kapatmak veya numarayı değiştirmek de okumayı engeller.
- **Ekran:** kart yalnız katılımcıya ve açık teslimde. İzin yoksa açıklama + "Profili düzenle"; karşı tarafınki varsa numara + "Kopyala", yoksa "Karşı taraf henüz paylaşmadı."
- **Sınırlar:** görülen numara geri alınamaz; açık ekrandaki numara izin kapatılınca ekran yeniden açılana kadar kalabilir; teslim bitince belge durur ama karşı tarafça okunamaz.
- **Kapsam dışı:** favoriler (US-16, S) bu adımda yapılmadı; kullanıcıya soruldu.
- **Test:** P-T6 sağlayıcı paylaş/durdur ve eski numara · P-T7 kart durumları · P-T8 kimlere/hangi durumda görünür · P-T9 küçük ekran ×2 taşma yok · P-T10 kural koşulları dosyada.
- **Çalıştırıldı (2026-12-25):** `test/contact_share_test.dart` (P-T6…T10); tüm paket 653 test geçti, `flutter analyze` uyarısız. Kural `mobilders-app`'e yayınlandı (2026-12-25); emülatörde ve cihazda denenmedi.

# Modül: profile-settings

> Durum (2026-12-24): **P-1 kodlandı; kural yayında; ekran simulatörde görüldü, canlıda kaydetme denenmedi.** Gereksinim: US-04. Veri: `04` §3.1.

## 1. Aşamalar
| Adım | İçerik | Durum |
|---|---|---|
| P-1 | Profili görme ve düzenleme (ad, ilçe, telefon, paylaşım tercihi) | ✔ kod + test |
| P-2 | Teslimde telefonu karşı tarafa gösterme | bekliyor |

## 2. P-1
- **Kim:** `user/moderator/admin`, engelsiz, yalnız kendi profili. `viewer` yalnız okur.
- **Alanlar:** ad soyad (2–60), ilçe (isteğe bağlı), cep telefonu (isteğe bağlı, `05XXXXXXXXX`; boşluk, tire, `+90` sadeleştirilir), "Teslimde telefonumu paylaş" (varsayılan kapalı; telefon yoksa hep kapalı).
- **Etki:** profildeki ilçe yeni ilan formunda hazır seçili gelir, değiştirilebilir.
- **Gizlilik:** telefonu yalnız sahibi ve (kullanıcı belgesini okuyabildikleri için) moderatör/yönetici okuyabilir. Diğer kullanıcılara henüz gösterilmez (P-2).
- **Sınır:** ad değişince eski talep ve konuşmalardaki ad güncellenmez.

## 3. Test
P-T1 telefon doğrulama · P-T2 form kaydetme · P-T3 hata iletisi · P-T4 düğme görünürlüğü · P-T5 küçük ekran ×2 taşma yok.

# Modül: account (hesap silme)

> Durum (2026-12-31): kod + test; kural yayınlandı; cihazda denenmedi. Gereksinim: `02` US-07.

## 1. Kim, nasıl
- Profil → **Hesabımı sil**. Yalnız `user` rolü (engelli değil). Moderatör/yönetici önce rolünü bıraktırmalıdır.
- Şifre yeniden istenir, ardından onay penceresi. Geri alınamaz.

## 2. Engeller (istemci denetler)
Süren teslim silmeyi durdurur: kendi ilanı `matched`/`under_review` ya da onaylı talebinin teslimi açık.

## 3. Ne olur
| Veri | Sonuç |
|---|---|
| Profil (`users/{uid}`: ad, e-posta, telefon, ilçe) ve giriş kimliği | silinir |
| Onay bekleyen / reddedilen ilanlar ve fotoğrafları | silinir |
| Yayındaki ilanlar | kapatılır; konum ve fotoğraflar silinir |
| Kapanmış ilanların fotoğrafları | silinir (ilan metni kayıt olarak kalır) |
| Bekleyen talepler | geri çekilir |
| Favoriler, bildirim durumu | silinir |
| Geçmiş talep, teslim, mesaj, şikayet, işlem günlüğü | karşı tarafın kaydı olduğu için kalır; adınız görünebilir |

## 4. Sınırlar
Adımlar tek işlem değildir; yarıda kalırsa yeniden denenir. Kural, açık teslim engelini denetlemez.

## 5. Test
AD-T1 engel iletisi · AD-T2 şifre ve onay akışı · AD-T3 düğme yalnız `user` rolünde · kural testi.

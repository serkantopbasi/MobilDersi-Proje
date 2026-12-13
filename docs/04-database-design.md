# 04 – Veri Tabanı Tasarımı (Cloud Firestore)

Hedef: en az 15 koleksiyon. Aşağıdaki tablo **şu an gerçekten kodlanmış** olanları gösterir; planlanan koleksiyonlar konu netleştikçe buraya eklenecek.

## Uygulanan
### `users/{uid}`
| Alan | Tip | Açıklama |
|---|---|---|
| `email` | string | Kayıt e-postası, **küçük harf**, sonradan değişmez (kural: `email == request.auth.token.email`) |
| `displayName` | string | Ad soyad |
| `role` | string | `admin` \| `moderator` \| `user` (varsayılan `user`) |
| `createdAt` | timestamp | Sunucu zamanı |

Model: `lib/models/app_user.dart`. Kurallar: `docs/06-authentication-authorization.md`.

## Planlanan (henüz yok)
kategoriler, ilçeler/mahalleler, ilanlar, ilan fotoğrafları, eşleşmeler, sahiplik talepleri, mesajlar, bildirimler, teslim kayıtları, raporlar, işlem günlüğü, ayarlar vb. İlişkiler ve alanlar ilgili modül prompt'unda tanımlanacak.

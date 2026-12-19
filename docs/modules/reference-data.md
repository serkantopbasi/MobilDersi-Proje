# Modül 03 – Referans Veriler (`reference-data`)

> Durum: **Kodlandı, otomatik testler geçti (148/148). Kurallar `mobilders-app` projesine yayınlandı (canlı kural geri okundu); cihazda ve Rules Playground'da denenmedi** (2026-12-17). Ayrıntılı prompt: [`docs/prompts/reference-data.md`](../prompts/reference-data.md).
> Kaynaklar: `02` §4 · `04` §3.3–3.6 · `05` S-19, S-26 · `03` A-6.

## Amaç ve kapsam
İlan formunun ve filtrelerin kullanacağı **kategori, ilçe, mahalle, teslim noktası** verilerini saklar; giriş yapmış herkese okutur, yalnızca yetkili rollere yönettirir.
Kapsam dışı: `role_permissions` (yönetici modülüne taşındı), uydurma mahalle/teslim noktası verisi, harita.

## Veri ve yetki özeti
| Koleksiyon | Okuma | Yazma (oluştur/güncelle) | Silme |
|---|---|---|---|
| `categories`, `districts`, `neighborhoods` | giriş yapmış herkes | admin | kapalı (pasifleştir) |
| `drop_off_points` | giriş yapmış herkes | moderatör, admin | kapalı (pasifleştir) |
Engellenmiş hesap yazamaz (`notBlocked()`).

## Ekranlar
S-19 Teslim noktaları (tüm roller; moderatör/admin yönetir) · S-26 Tanım yönetimi (admin; Kategoriler/İlçeler/Mahalleler) · Yönetim ana ekranı (admin sekmesi).

## Önemli kurallar
Pasifleştirme silmenin yerine geçer · ad benzersizliği istemcide denetlenir (kurallar zorlayamaz) · varsayılan veri yalnızca olmayan kayıtları yazar · mahalle/teslim noktası verisini yönetici girer.

## Bilinen sınırlar
- Kurallar emülatörle/Rules Playground ile test edilmedi; elle kontrol listesi prompt §9'da.
- Ad benzersizliği yalnızca istemcide denetlenir; iki yönetici aynı anda aynı adı eklerse çift kayıt oluşabilir.
- İlçe listesi hafızadan yazıldı, resmî kaynakla **doğrulanmadı**.
- Mahalle ve teslim noktası verisi yok; yönetici girer.
- `02` §4 matrisindeki yönetici silme yetkisi bu koleksiyonlarda **kapatıldı** (pasifleştirme).

## Test özeti
Model, doğrulayıcı, provider, ekran ve rol görünürlüğü testleri; numaralar prompt §9'da. Kurallar emülatörle test **edilmez**, elle kontrol listesi vardır.

# Modül 03 – Referans Veriler (`reference-data`)

> Durum (2026-12-28): **Kodlandı; kurallar yayında, kural testiyle sınandı. Gerçek veri varsayılan veride (aşağıda); canlıya 2026-12-28'de yüklendi.** Ayrıntılı prompt: [`docs/prompts/reference-data.md`](../prompts/reference-data.md).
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
Pasifleştirme silmenin yerine geçer · ad benzersizliği istemcide denetlenir (kurallar zorlayamaz) · varsayılan veri yalnızca olmayan kayıtları yazar · teslim noktalarını yönetici etkinleştirir, eksik mahalleyi yönetici ekler.

## Bilinen sınırlar
- Kurallar emülatörle/Rules Playground ile test edilmedi; elle kontrol listesi prompt §9'da.
- Ad benzersizliği yalnızca istemcide denetlenir; iki yönetici aynı anda aynı adı eklerse çift kayıt oluşabilir.
- Mahalle listesi üçüncü taraf kaynaktandır (aşağıda).
- Teslim noktaları pasif yüklenir; kurumların eşya kabul ettiği teyit edilmedi.
- `02` §4 matrisindeki yönetici silme yetkisi bu koleksiyonlarda **kapatıldı** (pasifleştirme).

## Gerçek veri (Aşama 9, 2026-12-25)
- **İlçeler:** 13 ilçe ve yazımları (Arapgir, Pütürge) [Büyükşehir Belediyesi](https://www.malatya.bel.tr/iletisim) ilçe menüsü ve [TurkiyeAPI](https://api.turkiyeapi.dev/v1/provinces/44) ile karşılaştırıldı; uygulamadaki listeyle aynı. Valilik sayfası açılmadığından (HTTP 500) oradan teyit edilmedi.
- **Teslim noktaları** (kurumların kendi iletişim sayfalarından): [Battalgazi](https://www.battalgazi.bel.tr/iletisim), [Yeşilyurt](https://yesilyurt.bel.tr/iletisim/hizmet-binalari), [Büyükşehir](https://www.malatya.bel.tr/iletisim), [MOTAŞ](https://www.motas.com.tr/iletisim). Hepsi **pasif** yüklenir: hiçbir sayfa elden eşya kabul edildiğini yazmıyor (MOTAŞ yalnız [çevrimiçi kayıp başvurusu](https://motas.com.tr/kayip-esya) alıyor). Emniyet sayfası açılmadığından emniyet noktası eklenmedi.
- **Mahalleler (yalnız Malatya, il 44):** [TurkiyeAPI v2](https://api.turkiyeapi.dev/v2/provinces/44/neighborhoods) (TÜİK tabanlı, veri sürümü 2025, proje MIT lisanslı; 2026-12-25'te indirildi). 13 ilçede 719 mahalle `lib/core/neighborhood_seed.dart` içinde; resmî kurum listesiyle tek tek karşılaştırılmadı. Yükleme: 400'lük toplu yazımlar, aynı ilçede aynı adlı kayıt varsa atlanır.
- **Bilinen maliyet:** uygulama tüm mahalleleri canlı akışla okur (oturum başına ~719 okuma). Ücretsiz günlük kota (50.000 okuma) için ilçe seçilince okuma ileride yapılabilir.

## Canlıya yükleme
- **2026-12-28:** canlı veritabanı bu dört koleksiyonda boştu ve projede yönetici hesabı yoktu. Kullanıcının isteğiyle varsayılan veri proje sahibi yetkisiyle (Firebase CLI oturumu) **bir kez** doğrudan yazıldı: 9 kategori, 13 ilçe, 719 mahalle, 4 pasif teslim noktası; yalnız ekleme, sayılar oturumsuz okumayla doğrulandı. Bu yazım güvenlik kurallarından geçmez ve **işlem günlüğünde görünmez**.
- Aynı gün, kullanıcının onayıyla projedeki tek hesabın rolü aynı yolla `admin` yapıldı (ilk yönetici; o da işlem günlüğünde görünmez).
- Sonraki yüklemeler uygulamadan yapılır: yönetici → Yönetim → Tanımlar → menü → "Varsayılan verileri yükle" (tekrar basmak yineleme yapmaz).

## Test özeti
Model, doğrulayıcı, provider, ekran ve rol görünürlüğü testleri; numaralar prompt §9'da. Kurallar emülatörle test **edilmez**, elle kontrol listesi vardır.

# Modül: saved-search (kayıtlı arama)

> Durum (2026-12-31): kod + test; kural yayınlandı; cihazda denenmedi. Gereksinim: `02` US-33. Prompt: [`docs/prompts/saved-search.md`](../prompts/saved-search.md).

## 1. Amaç ve kapsam
Kullanıcı aradığı türden ilan yayınlanınca uygulama içinde haber alır. Push bildirim kapsam dışıdır.

## 2. Veri
`saved_searches/{uid}` = `{entries: [...], updatedAt}`. Her giriş: `type` (kayıp/bulunan), isteğe bağlı `categoryId/Name`, `districtId/Name`, `createdAt`. Model `SavedSearch`; bozuk giriş atlanır.

## 3. Ekran
Profil → **Kayıtlı aramalar**: tür seçimi, kategori ve ilçe ("Tümü" seçilebilir), **Aramayı kaydet**, kayıtlı aramalar ve silme düğmesi.

## 4. İş kuralları
- En çok **5** arama; aynı filtre iki kez kaydedilmez.
- Aramaya uyan, **başkasının** yayındaki ilanı, arama kaydedildikten sonra yayınlandıysa **uygulama içi bildirim** olur.

## 5. Yetki
Yalnız sahibi okur ve yazar; engelli kullanıcı yazamaz. `viewer` ve misafirde düğme yoktur. Kural: en çok 5 giriş, `updatedAt` sunucu zamanı.

## 6. Hata durumları
Tekrar ve sınır aşımı açık iletiyle bildirilir; okuma hatasında hata bandı; yazma sırasında düğmeler kilitlenir; çevrimdışıyken yazma engellenir.

## 7. İlişkiler
`items` (eşleştirilen ilanlar), `messaging-notifications` §7 (bildirim), `account` (hesap silinince silinir).

## 8. Sınırlar
Bildirim cihazda türetilir; yalnız yüklü (en yeni) ilanlara bakılır. Uygulama kapalıyken haber verilmez.

## 9. Test
KA-T1…T4 (`test/saved_search_test.dart`), kural testi.

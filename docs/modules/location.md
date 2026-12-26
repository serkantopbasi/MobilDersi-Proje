# Modül 06 – Konum: İlan Konumu ve Teslimde Süreli Canlı Paylaşım (`location`)

> Durum: **Kodlandı ve otomatik testlerden geçti (2026-12-21); kurallar 2026-12-21'de `mobilders-app`'e YAYINLANDI (emülatörde/Playground'da denenmedi), cihazda DENENMEDİ.** Ayrıntılı prompt: [`docs/prompts/location.md`](../prompts/location.md).
> Kaynaklar: kullanıcı isteği (2026-12-21) · `02` §4–§5, §7 · `04` §3.7, §3.11 · `claims-handover` modülü (teslim).
> Kullanıcı kararları: **K-8** ilana konum eklenir (öncelikli) · **K-9** canlı paylaşım yalnız teslimdeki iki taraf arasında, süreli · **K-10** uygulama içi harita **yok**; koordinat, mesafe ve "Haritada aç".

## 1. Amaç ve kapsam
Kayıp/bulunan eşyanın **nerede** kaybolduğu/bulunduğunu ilana yaklaşık konumla bağlamak, kullanıcıya "bana ne kadar uzak" bilgisini vermek ve yüz yüze teslimde iki tarafın birbirini bulmasını kolaylaştırmak.
- **Kapsam içi:** (1) ilana isteğe bağlı **yaklaşık konum** (GPS ile, ~100 m hassasiyete yuvarlanmış) · (2) ilan detayında konum, mesafe ve "Haritada aç" · (3) İlanlar listesinde **Yakınlık** sıralaması · (4) teslim ekranında **süreli canlı konum paylaşımı** (S-16'ya eklenir) · (5) izin akışı, kurallar, testler.
- **Kapsam dışı:** uygulama içi harita (API anahtarı ve faturalandırma gerekir; ayrı karar) · arka planda sürekli takip · adresten koordinat bulma (geocoding) · konuma göre bildirim · moderatörün canlı konumu izlemesi · konum geçmişi.

## 2. Veri
| Kaynak | Alan | Not |
|---|---|---|
| `items/{id}` | `location` (GeoPoint, **isteğe bağlı**) | Olayın **yaklaşık** yeri; kayıtta 3 ondalığa (≈110 m) yuvarlanır. Kurallar yalnız geçerli enlem/boylam ve Türkiye sınırlarını denetler |
| `handovers/{id}/live_locations/{uid}` *(yeni, 19. koleksiyon)* | `uid`, `location` (GeoPoint, **tam hassasiyet**), `accuracy` (m), `startedAt`, `expiresAt` (≤ 60 dk), `updatedAt` | Belge kimliği = paylaşan kullanıcı. Yalnız teslimin iki tarafı okur/yazar; süre dolunca yazma kapanır |

## 3. Davranış kuralları
1. Konum **hiçbir yerde otomatik** alınmaz. Kullanıcı düğmeye basınca izin istenir; reddederse ilan konumsuz da verilir.
2. İlan konumu **yaklaşıktır**: yuvarlama istemcide yapılır (kural zorlayamaz). Bulunan eşyada kullanıcı kendi evi gibi hassas bir yeri işaretlememesi için formda uyarı gösterilir.
3. İlan konumu, ilanı gören **herkese** (giriş yapmış kullanıcılar) görünür; yalnızca yuvarlanmış koordinattır.
4. **Mesafe** yalnız cihazda hesaplanır (kullanıcının konumu **sunucuya yazılmaz**). Kullanıcı izin vermezse mesafe gösterilmez, sıralama "Yakınlık" seçilemez uyarısı verir.
5. **Yakınlık sıralaması:** konumlu ilanlar mesafeye göre artan, konumsuzlar sonda; mevcut tür/kategori/ilçe/arama süzgeçleriyle birlikte çalışır.
6. **Canlı paylaşım yalnız** teslim `scheduled` iken, **katılımcı** tarafından, **açık rıza** penceresi onaylanınca başlar; en çok **60 dk**; kullanıcı her an durdurabilir; ekran kapanınca/uygulama arka plana gidince **durur** (arka plan takibi yok).
7. Karşı taraf yalnız **son bilinen** konumu, "n dk önce" ve mesafeyle görür; 2 dk'dan eski konum "güncel değil" etiketi alır; süre dolmuş paylaşım gösterilmez.
8. Teslim `completed/cancelled` olunca yeni konum yazılamaz; paylaşım belgeleri taraflarca silinebilir.
9. Moderatör/yönetici canlı konumu **göremez** (K-9).

## 4. Ekranlar
| Ekran | Değişiklik |
|---|---|
| S-10 İlan ver/düzenle | "Konum (isteğe bağlı)" bölümü: **Konumumu kullan**, eklendiyse koordinat özeti ve **Kaldır**, gizlilik notu |
| S-07 İlan detayı | Konum satırı, **Haritada aç**, izin verilmişse "Size ~x km" |
| S-06 İlanlar | **Yakınlık** sıralama çipi; kartta mesafe |
| S-16 Teslim planı | "Canlı konum" kartı: rıza + başlat/durdur, karşı tarafın son konumu ve **Haritada aç** |

## 5. Hata ve kenar durumları
İzin reddedildi → açıklama + "Ayarlar'ı aç" yönlendirmesi (kalıcı red) · konum servisi kapalı → uyarı · zaman aşımı/zayıf sinyal → "Konum alınamadı, tekrar deneyin" · Türkiye dışı/sahte koordinat → kural reddi · çevrimdışı → paylaşım yazımı hata verir, kullanıcıya gösterilir · simülatörde sahte konum kullanılır.

## Bilinen sınırlar (şimdiden)
- Canlı paylaşım yalnız **ön planda** çalışır; arka plan konum iznine ve sürekli servis kullanımına girilmedi.
- Yuvarlama ve "konumu sunucuya yazma" kuralları **istemci tarafında**; kural yalnız biçim ve aralığı denetler.
- Harita uygulaması dış uygulamada açılır (`url_launcher`); cihazda harita yoksa tarayıcıya düşer.
- Kurallar emülatörle test edilemeyecek (emülatör kurulmadı); Rules Playground ile elle denenmelidir.
- Konum verisi KVKK açısından **kişisel veridir**; saklama süresi ve aydınlatma metni projenin gizlilik metnine eklenmelidir (henüz yok).

## 6. İlişkiler
Girdi: `items` (form, detay, liste), `claims-handover` (teslim, katılımcılar). Çıktı: ileride `reports-statistics` (ilçe/bölge yoğunluğu), `messaging` (buluşma anlaşması).

## 7. Test özeti (plan; ayrıntı prompt §9)
Yuvarlama, mesafe (Haversine), biçimlendirme, sınır denetimi; konum sağlayıcısı (izin durumları); ilan formu konum bölümü; detay konum/mesafe; liste yakınlık sıralaması; canlı paylaşım başlat/durdur/süre dolumu/eski konum; kural elle listesi. **Çalıştırıldı:** `geo_test` (9), `location_provider_test` (12), `location_screens_test` (16) geçti; tüm paket **512 test** geçti, `flutter analyze` yeni uyarı vermedi.

## Uygulama notları (kodla tutarlılık)
- Kod: `lib/core/geo.dart`, `lib/models/live_location.dart`, `lib/services/location_service.dart`, `lib/repositories/live_location_repository.dart`, `lib/providers/{location,live_share}_provider.dart`, `lib/widgets/{location_field,item_location_block,live_location_card}.dart`; `ItemFormScreen`, `ItemDetailScreen`, `ItemsScreen`, `HandoverScreen` bağlandı.
- Kurallar: `firestore.rules` içine `validGeo`, `items.location`, `handovers/{id}/live_locations/{uid}` eklendi. **Yalnız `firebase deploy --dry-run` ile derlendi; yayınlanmadı, emülatörde/Rules Playground'da denenmedi.**
- Platform: Android `ACCESS_FINE/COARSE_LOCATION`, iOS `NSLocationWhenInUseUsageDescription`; `geolocator`, `url_launcher` (+ test için `fake_async`) eklendi.

## Açık maddeler
- **A-1:** Uygulama içi harita istenirse ayrı modül (Google Maps/OSM seçimi, anahtar ve faturalandırma).
- **A-2:** Gizlilik/aydınlatma metni (KVKK) ve konum saklama süresi.
## Düzeltme (2026-12-25)
Emülatör kural testi `validGeo` hatasını buldu: `g.latitude` / `g.longitude` alan olarak okunuyordu; `latlng` için `latitude()` / `longitude()` gerekir. Canlı kural konumlu ilan yazmayı ve canlı konum paylaşımını reddediyordu. `firestore.rules` düzeltildi, emülatörde doğrulandı (`../test-rules.md`). **Canlıya yayınlandı (2026-12-25); canlıda denenmedi.**

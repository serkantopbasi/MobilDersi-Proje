# PROMPT 08 – Konum: İlan Konumu, Mesafe ve Teslimde Süreli Canlı Paylaşım  ·  Sürüm 1

> Üretim sırası: bu prompt → `04` güncellemesi → paket/izinler → `firestore.rules` → çekirdek (`geo`) → servis/repository/provider → ekranlar → testler → "Süreç kaydı".
> Modül özeti: `docs/modules/location.md`. Önceki: `items.md`, `claims-handover.md`.

## 1. Rol ve bağlam (yapay zekâya verilen talimat)
Sen kıdemli bir Flutter/Firebase geliştiricisisin. **Bulan Var** uygulamasına konum özelliğini ekliyorsun. Katmanlar `models → repositories/services → providers → screens`; ekranlar Firestore'a ve cihaz sensörüne **doğrudan erişmez** (servis arayüzü üzerinden); metinler Türkçe; renkler tema şemasından; Cloud Functions yoktur. **Yeni paketler yalnız şunlardır:** `geolocator` (izin + konum), `url_launcher` (harita uygulamasını açma). Uygulama içi harita **yoktur**. Kullanıcıya ait konum **sunucuya yazılmaz** (ilan konumu ve teslimde paylaşılan canlı konum hariç). Önce bu şartnameyi uygula, sonra kod, sonra test; bulduğun hataları süreç kaydına dürüstçe yaz; doğrulanmayanı "denendi/yayında" diye yazma.

## 2. Amaç, kapsam, kapsam dışı
Bkz. modül dokümanı §1. Kapsam dışı: harita görünümü, arka plan takibi, geocoding, konum bildirimi, moderatör izlemesi.

## 3. Çekirdek (`lib/core/geo.dart`, saf Dart, paket bağımsız)
```
class GeoPos { final double lat, lng; const GeoPos(this.lat, this.lng); ==/hashCode; }
double roundCoord(double v)            // (v*1000).round()/1000  → ≈110 m
GeoPos approximate(GeoPos p)           // iki koordinatı yuvarlar
bool isValidGeo(double lat, double lng) // −90..90, −180..180, NaN/∞ değil
bool inTurkey(GeoPos p)                // lat 35.8–42.2, lng 25.6–44.9 (kaba kutu)
double distanceMeters(GeoPos a, GeoPos b)  // Haversine, R = 6371000
String formatDistance(double m)        // önce 10 m'ye yuvarla (r); r<1000 → "850 m"; aksi halde km: <10 km → bir ondalık "2,3 km" (r=1000 → "1,0 km"); ≥10 km → "14 km"; ondalık ayırıcı virgül
String formatCoord(GeoPos p)           // "38.355, 38.309" (3 ondalık, nokta)
Uri mapsUri(GeoPos p)                  // https://www.google.com/maps/search/?api=1&query=LAT,LNG
String agoText(DateTime t, DateTime now) // "az önce" (<1 dk) / "n dk önce" / "n sa önce"
```
`AppConstants`: `liveShareMinutes = 60`, `liveStaleSeconds = 120`, `liveWriteIntervalSeconds = 10`, `liveDistanceFilterMeters = 15`.

## 4. Veri modelleri
- `Item` + `GeoPos? location`; `ItemDraft` + `GeoPos? location`. `Item.fromMap`: `location` yalnız `GeoPoint` ise ve `isValidGeo` ise okunur, aksi halde `null` (bozuk veri çökmez).
- `LiveLocation` (`lib/models/live_location.dart`): `uid, GeoPos pos, double accuracy, DateTime startedAt, DateTime expiresAt, DateTime? updatedAt`; `bool isExpired(now)`; `bool isStale(now)` = `updatedAt` yoksa veya `now − updatedAt > liveStaleSeconds`. `fromMap` bozuk veride `null`'a düşer (kullanılamaz kayıt atlanır).
- `04` güncellemesi: §3.7'ye `location`; yeni §3.19 `live_locations` (alt koleksiyon `handovers/{id}/live_locations/{uid}`); `§1` koleksiyon sayısı 19.

## 5. Servis (`lib/services/location_service.dart`)
```
enum LocationFailure { serviceDisabled, denied, deniedForever, timeout, unknown }
class LocationResult { final GeoFix? fix; final LocationFailure? failure; }
class GeoFix { final GeoPos pos; final double accuracy; }
abstract class LocationService {
  Future<LocationResult> current();                       // izin akışı + tek seferlik konum (zaman aşımı 12 sn)
  Stream<GeoFix> watch({int distanceFilterMeters});       // izin zaten alınmış varsayılır; hata → akış hatası
  Future<bool> openMaps(GeoPos p);                        // url_launcher, harici uygulama; başarısızsa false
  Future<void> openSettings();                            // kalıcı red için
}
class GeolocatorLocationService implements LocationService { ... }
```
İzin akışı: servis kapalı → `serviceDisabled`; `checkPermission` → `denied` ise `requestPermission`; hâlâ `denied` → `denied`; `deniedForever` → `deniedForever`. Doğruluk `LocationAccuracy.high`. Testlerde `FakeLocationService` kullanılır.
Platform: Android `ACCESS_FINE_LOCATION` + `ACCESS_COARSE_LOCATION`; iOS `NSLocationWhenInUseUsageDescription` ("Yakınınızdaki ilanları göstermek ve ilanınıza konum eklemek için konumunuzu kullanırız."). Arka plan izni **eklenmez**.

## 6. Backend
### 6.1 `items` kuralları (mevcutlara ek)
`validItemKeys` izinli alan listesine `location` eklenir (zorunlu değil). `validItemContent`: `!('location' in d.keys()) || validGeo(d.location)`; `validGeo(g)`: `g is latlng`, `g.latitude` 35.8–42.2, `g.longitude` 25.6–44.9. `ownerEditsItem` `affectedKeys` listesine `location` eklenir. Mevcut kurallar ve konumsuz ilanlar **bozulmaz**.
### 6.2 `handovers/{hid}/live_locations/{uid}`
| İşlem | Kim | Koşul |
|---|---|---|
| read | teslimin katılımcıları | `request.auth.uid in get(handovers/$(hid)).data.participants` |
| create | katılımcı, engelsiz | kimlik `== request.auth.uid`; teslim `status == 'scheduled'`; yalnız `uid, location, accuracy, startedAt, expiresAt, updatedAt`; `uid == auth.uid`; `startedAt == updatedAt == request.time`; `expiresAt > request.time` ve `≤ request.time + 60 dk`; `validGeo`; `accuracy` sayı 0–10000 |
| update | aynı kullanıcı | teslim `scheduled`; `resource.data.expiresAt > request.time` (süre dolduysa yok); yalnız `location, accuracy, updatedAt` değişir; `updatedAt == request.time`; `validGeo` |
| delete | belge sahibi | her zaman (paylaşımı durdurma) |
Moderatör/yönetici **okuyamaz**. Dizin gerekmez (belge kimliğiyle okunur; liste `uid`siz iki belgedir).
### 6.3 Repository'ler
`ItemRepository` mevcut `_content` içine `if (d.location != null) 'location': GeoPoint(...)` eklenir; **güncellemede** konum kaldırılmışsa `FieldValue.delete()`.
`LiveLocationRepository` (`lib/repositories/live_location_repository.dart`): `watchPeer(handoverId, peerUid)` → `Stream<LiveLocation?>` · `start(handoverId, uid, GeoFix, expiresAt)` · `push(handoverId, uid, GeoFix)` · `stop(handoverId, uid)` (belgeyi siler). `FirestoreLiveLocationRepository` uygular; `updatedAt = serverTimestamp`.

## 7. İstemci mantığı
- **`LocationProvider(service)`** (uygulama genelinde tek): `GeoFix? lastFix`, `LocationFailure? failure`, `bool locating`; `Future<bool> locate()` (`service.current()`; başarıda `lastFix`, hatada `failure`; `busy` guard); `double? distanceTo(GeoPos?)` (`lastFix` ve hedef varsa); `String? failureMessage` (Türkçe: serviceDisabled "Konum servisi kapalı. Cihaz ayarlarından açın.", denied "Konum izni verilmedi.", deniedForever "Konum izni kapalı. Ayarlardan izin verin.", timeout "Konum alınamadı. Açık alanda tekrar deneyin.", unknown "Konum alınamadı."); `clear()`.
- **Yakınlık sıralaması:** `core/geo.dart` içinde `List<Item> sortByDistance(List<Item>, GeoPos origin)` — konumlular artan mesafe (eşitlikte `createdAt` yeni önce), konumsuzlar sonda, sıra kararlı. `ItemsScreen` yerel durumu (`_nearby`) ile uygular; `ItemsProvider` **değişmez**.
- **`LiveShareProvider(repo, service, {now})`:** `bind(handoverId, myUid, peerUid)` / `unbind()` (ekran açılıp kapanırken); `LiveLocation? peer` (akıştan), `bool sharing`, `DateTime? myExpiresAt`, `String? error`, `busy`. `startSharing(Handover h)`: teslim `scheduled` ve katılımcı değilse reddeder; `service.current()` ile ilk konum → `repo.start(expiresAt = now + 60 dk)`; ardından `service.watch(distanceFilter 15)` akışını dinler ve **en çok 10 sn'de bir** `repo.push` yapar; süre dolunca veya `stop()`/`unbind()`/`dispose` olunca akışı iptal eder ve `repo.stop` çağırır. Ön plan dışına çıkınca durdurma: ekran `WidgetsBindingObserver` ile `paused` olunca `stopSharing()` çağırır. `peerVisible(now)` = `peer != null && !peer.isExpired(now)`; `peer.isStale` etiketi için kullanılır. Hatalar Türkçe `error`; yetki reddi "Paylaşım başlatılamadı; teslim planlı olmalı."
- Rıza: paylaşım başlamadan önce `AlertDialog` ("Konumunuz yalnızca bu teslimin diğer tarafıyla, en çok 60 dakika paylaşılır. İstediğiniz an durdurabilirsiniz. Uygulama arka plana giderse paylaşım durur."; "Vazgeç" / "Paylaş").

## 8. Ekranlar
### 8.1 S-10 `ItemFormScreen` — "Konum (isteğe bağlı)" bölümü
Bölüm başlığı + açıklama "Eşyanın kaybolduğu/bulunduğu yeri yaklaşık (~100 m) olarak ekleyebilirsiniz." Konum yoksa `OutlinedButton.icon` **"Konumumu kullan"**; basınca `locate()`; başarıda `approximate()` ile `GeoPos` tutulur ve özet "Yaklaşık konum eklendi: 38.355, 38.309" + **"Kaldır"**; hata `failureMessage` bandı + `deniedForever` ise "Ayarlar'ı aç" düğmesi. `locating` iken düğme kilitli ve gösterge. `found` iken ek uyarı: "Kendi evinizin/iş yerinizin konumunu işaretlemeyin." Düzenlemede mevcut konum gösterilir ve kaldırılabilir. `busy` iken tüm bölüm kilitli. Taslağa `location` yazılır; konum eklemek **zorunlu değildir**.
### 8.2 S-07 `ItemDetailScreen`
`location != null` ise satır "Konum: 38.355, 38.309 (yaklaşık)" ve `TextButton.icon` **"Haritada aç"** (`service.openMaps`; false → SnackBar "Harita açılamadı."). Kullanıcının konumu biliniyorsa "Size yaklaşık 2,3 km"; bilinmiyorsa **"Uzaklığımı göster"** düğmesi (`locate()`); otomatik konum alma yok.
### 8.3 S-06 `ItemsScreen`
Arama satırı altında/yanında **"Yakınlık"** `FilterChip`: açılınca `locate()`; başarıda liste `sortByDistance`; başarısızsa chip kapanır ve `failureMessage` SnackBar; kapanınca eski sıra. Kartta konum biliniyorsa mesafe etiketi (`formatDistance`). Sayaçlar ve diğer süzgeçler değişmez.
### 8.4 S-16 `HandoverScreen` — "Canlı konum" kartı
Yalnız `scheduled` ve katılımcıya görünür. Durumlar: paylaşmıyor → **"Konumumu paylaş (60 dk)"** (rıza penceresi); paylaşıyor → "Paylaşılıyor · kalan n dk" + **"Durdur"**; karşı taraf: yok → "Karşı taraf konum paylaşmıyor."; var → "Karşı tarafın konumu · n dk önce" + mesafe (kendi konumum biliniyorsa) + **"Haritada aç"**; `isStale` ise "Konum güncel değil" etiketi. Hata `ErrorBanner`. Ekran kapanınca/`paused` olunca paylaşım durur.

## 9. Test planı (Firebase'siz, cihazsız; `FakeLocationService`, `FakeLiveLocationRepository`)
**Birim `geo_test`:** yuvarlama (38.35549 → 38.355; negatif), `approximate`, `isValidGeo` (NaN, 91, 181), `inTurkey` sınırları, `distanceMeters` (aynı nokta 0; Malatya–Ankara ≈ 490 km ±5; küçük mesafe ≈ 111 m/0.001°), `formatDistance` (847→"850 m"; 994→"990 m"; 995→"1,0 km"; 1000→"1,0 km"; 2300→"2,3 km"; 9960→"10 km"; 14200→"14 km"), `formatCoord`, `mapsUri`, `agoText` sınırları (59 sn, 60 sn, 59 dk, 61 dk), `sortByDistance` (konumsuz sonda, eşitlikte yeni önce, kararlı).
**Model:** `Item.location` gidiş-dönüş, bozuk değer → `null`, aralık dışı → `null`; `LiveLocation` `isExpired/isStale` sınırları, bozuk veri atlanır.
**Provider:** `LocationProvider` — her `LocationFailure` için mesaj, başarıda `lastFix`, `busy` guard, `distanceTo`. `LiveShareProvider` — başlat (teslim `scheduled` değilse red, katılımcı değilse red), ilk konum `start` çağrısı ve 60 dk `expiresAt`, akıştan gelen konumların **10 sn kısıtlaması** (sahte saat), durdur `repo.stop` çağırır, süre dolunca otomatik durur, `unbind` temizler, karşı taraf eski/süresi dolmuş durumları, hata çevirisi.
**Widget:** `item_form` — konum yok/var/kaldır, izin hataları mesajları ve "Ayarlar'ı aç", `found` uyarısı, taslağa **yuvarlanmış** konum yazılır, konum zorunlu değil. `item_detail` — konum satırı, "Haritada aç" `openMaps` çağırır (false → SnackBar), "Uzaklığımı göster" → mesafe. `items_screen` — "Yakınlık" sıralama, hata → chip kapanır, kartta mesafe. `handover_screen` — kart yalnız `scheduled` + katılımcıda, rıza penceresi (Vazgeç/Paylaş), paylaşılıyor/durdur, karşı taraf eski etiketi ve mesafe, `paused` ile durur.
**Kural (elle, Rules Playground; otomatik değil):** [ ] `items`: konum geçerli aralıkta kabul, Türkiye dışı ve `latlng` olmayan red, sahibi düzenlemede konumu değiştirir, mevcut konumsuz ilan bozulmaz · [ ] `live_locations`: katılımcı kendi belgesini yazar/okur, başkası belgesi reddedilir, `scheduled` dışı red, 60 dk üstü `expiresAt` red, süre dolunca update red, moderatör okuyamaz, silme yalnız sahibi.
**Cihazda elle (işaretsiz kalır):** [ ] izin pencereleri (iOS/Android) · [ ] ilan konumu → detayda "Haritada aç" harita uygulamasını açar · [ ] "Yakınlık" sıralaması gerçek konumla · [ ] iki cihazla canlı paylaşım, 60 dk dolumu, arka plana gidince durma · [ ] izin reddi/kalıcı red akışı.

## 10. Kabul kriterleri
`firebase deploy --dry-run` ile kurallar derlenir; tüm otomatik testler geçer (önceki **360** dahil); `flutter analyze` temiz; her ekran izin reddinde çökmez ve açıklayıcı mesaj verir; konum olmayan ilanlar ve mevcut akışlar **bozulmaz**; kurallar **yayınlanıp canlı kural geri okunmadan** "yayında" yazılmaz; `docs/04`, `docs/01`, `docs/02`, `docs/05` ve modül dokümanı kodla tutarlı.

## 11. Diğer modüllerle ilişki
`items`: form/detay/liste. `claims-handover`: teslim ekranı ve `participants`. `messaging-notifications` (sonra): buluşma anlaşması. `reports-statistics` (sonra): bölge yoğunluğu.

## Süreç kaydı (PDD izlenebilirliği)
| Tarih | Olay |
|---|---|
| 2026-12-21 | Kullanıcı isteği: "konum bilgisi ekle; kişi konumu paylaşsın, takip edebilsin". Netleştirme: K-8 ilana konum (öncelikli, profesyonel seçim kullanıcıya bırakıldı → ilan konumu + mesafe/yakınlık + teslimde süreli paylaşım), K-9 yalnız teslimdeki iki taraf ve süreli, K-10 uygulama içi harita yok. Prompt v1 ve modül dokümanı yazıldı. **Kod, kural, test yok.** |
| 2026-12-21 | Kodlandı (paket/izin → `geo` → model → servis/repository/provider → kurallar → ekranlar). 37 yeni otomatik test; paket toplamı **512** geçti. **Kurallar yalnız derlendi, yayınlanmadı. Hiçbir şey gerçek cihazda/simülatörde denenmedi** (izin pencereleri, harita açma, iki cihazla paylaşım, arka plana geçince durma: elle denenecek). |
| 2026-12-21 | **Testin bulduğu hata:** `Item.toDraft()` `location` alanını taşımıyordu; ilan düzenlerken konum sessizce kaybolacaktı (LM-1). Düzeltildi. |
| 2026-12-21 | **Sapmalar:** (1) Rıza penceresi için mevcut `confirmDialog` kullanıldı. (2) `LiveShareProvider.expiresAt` sunucu saati sapmasına karşı **59 dk** (60 dk − 60 sn pay) yazılıyor; kural 60 dk üst sınırını aşmamak için. (3) `LiveShareProvider.myFix` eklendi (karşı tarafa mesafe için); prompt §7'de yoktu. (4) Test beklentisi düzeltmeleri: Malatya–Ankara Haversine ≈ 501 km (ilk beklenti 490 yanlıştı); `38.3095` kayan noktada `38.309` biçimlenir (ilanlarda zaten 3 ondalığa yuvarlı yazıldığından kullanıcıya etkisi yok). |
| 2026-12-21 | **Bilinen risk:** paylaşım ekranı kapanırken `unbind()` silme isteğini beklemeden gönderir; ağ yoksa belge süresi dolana kadar kalır (kurallar süre dolunca yazmayı kapatır, ama okumayı kapatmaz; arayüz `isExpired` ile gizler). |
| 2026-12-21 | **Yayınlandı:** `firebase deploy --only firestore --project mobilders-app` başarılı ("released rules", dizinler de). **Dosya bütün olarak yayınlandığından önceden yayınlanmamış `claims-handover` kuralları da canlıya çıktı.** Canlı kural geri okunmadı (kullanılabilir MCP aracı başka projeye bağlıydı); kurallar emülatör/Playground'da denenmedi, gerçek cihazda akış denenmedi. || 2026-12-25 | **Kural testinin bulduğu hata:** `validGeo` `latlng` alanlarını yanlış okuyordu; düzeltildi, 100/100 kural testi ve simülatörde konumlu ilan + canlı konum denendi. **Kullanıcı onayıyla ("Kuralı yayınla") `mobilders-app`'e yayınlandı; canlıda denenmedi.** |
| 2026-12-31 | **Harita görünümü (US-18)**; kullanıcı kararıyla K-10 değişti. `flutter_map` + OSM; HR-T1; gerçek karolarla denenmedi. |

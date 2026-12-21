# PROMPT 09 – Fotoğraf: Kamera/Galeriden İlan Görseli  ·  Sürüm 1

> Üretim sırası: bu prompt → `04` güncellemesi → paketler/izinler → çekirdek (`photo_compress`) → model → `PhotoPicker` servisi → repository/provider → kurallar → ekranlar → testler → "Süreç kaydı". Modül özeti: `docs/modules/photos.md`.

## 1. Rol ve bağlam
Kıdemli Flutter/Firebase geliştiricisisin. **Bulan Var**'a ilan fotoğrafı ekliyorsun. Katmanlar `models → repositories/services → providers → screens`; ekranlar Firestore'a ve kameraya **doğrudan erişmez** (`PhotoPicker`, `PhotoRepository` arayüzleri; testte sahteleri). Türkçe metin, renkler tema şemasından, Cloud Functions ve Storage **yok**. Yeni paketler yalnız: `image_picker` (kamera+galeri), `image` (saf Dart, küçültme/yeniden kodlama). Önce şartname, sonra kod, sonra test; hataları ve doğrulanmayanı süreç kaydına dürüstçe yaz.

## 2. Çekirdek (`lib/core/photo_compress.dart`, saf Dart)
```
const maxPhotos = 3, photoMaxBytes = 300 * 1024, photoMaxEdge = 1280;
Uint8List? shrinkPhoto(Uint8List input)
```
Çözümle (`img.decodeImage`; null → `null`); EXIF'i at; uzun kenar > 1280 ise oranı koruyarak küçült; JPEG `quality` 80 → 70 → 60 → 50 → 40 dene; ≤ 300 KB olanı döndür; hâlâ büyükse uzun kenarı 960 sonra 720'ye indirip yeniden dene; yine olmazsa `null`. `compute` ile arka plan isolate'ında çağrılır (`Future<Uint8List?> shrinkPhotoAsync`).

## 3. Model (`lib/models/item_photo.dart`)
`ItemPhoto { String id, itemId; int order; Uint8List bytes; String createdBy; }`. `fromMap(id, m)`: `inlineData` geçerli base64 değilse veya boşsa **`null`** (bozuk kayıt atlanır, çökmez); `order` int değilse `null`. `String encode(Uint8List)` = base64.
`04`: §3.8 güncellenir (`order`, `sizeBytes`, kimlik biçimi `itemId_order`).

## 4. Servis ve repository
```
enum PhotoSource { camera, gallery }
enum PhotoFailure { denied, deniedForever, cancelled, invalid, tooLarge, unknown }
class PickedPhoto { final Uint8List? bytes; final PhotoFailure? failure; }
abstract class PhotoPicker { Future<PickedPhoto> pick(PhotoSource s); Future<void> openSettings(); }
```
`ImagePickerPhotoPicker`: `ImagePicker.pickImage(source, maxWidth: 1600, maxHeight: 1600, imageQuality: 85)`; `null` dönerse `cancelled`; `PlatformException` kodu `camera_access_denied`/`photo_access_denied` → `denied` (ya da `*_restricted`/kalıcı red → `deniedForever`); baytları `shrinkPhotoAsync` ile küçült; `null` → `tooLarge`; diğer hata → `unknown`.
```
abstract class PhotoRepository {
  Future<List<ItemPhoto>> load(String itemId, int count);      // order 0..count-1 belgelerini okur
  Future<void> save(String itemId, String uid, List<PhotoSlot> photos, int previousCount);
}
class PhotoSlot { final Uint8List bytes; final int? originalOrder; }   // originalOrder: zaten kayıtlı yer
```
`FirestorePhotoRepository.save` tek `WriteBatch`: `photos[i]` için `originalOrder != i` ise `item_photos/{itemId}_{i}` yazılır; `previousCount > photos.length` ise fazla `_i` belgeleri silinir; ilan belgesi `{photoCount: photos.length, updatedAt: serverTimestamp}` güncellenir. **Hepsi tek batch**: ya tamamı ya hiçbiri.

## 5. Kurallar (`firestore.rules`)
```
function photoItem(pid) { return itemDoc(pid.split('_')[0]); }
match /item_photos/{pid} {
  allow read: if photoItem(pid).status == 'active'
    || (signedIn() && (photoItem(pid).createdBy == request.auth.uid || isModerator()));
  allow create, update: if signedIn() && notBlocked()
    && photoItem(pid).createdBy == request.auth.uid
    && photoItem(pid).status in ['pending', 'rejected']
    && validPhoto(request.resource.data, pid);
  allow delete: if signedIn() && notBlocked()
    && ((photoItem(pid).createdBy == request.auth.uid && photoItem(pid).status in ['pending','rejected'])
        || isModerator());
}
validPhoto(d, pid): keys hasOnly/hasAll [itemId, order, inlineData, sizeBytes, createdBy, createdAt];
  d.order is int 0..2; pid == d.itemId + '_' + string(d.order);
  d.inlineData is string, size ≤ 410000; d.sizeBytes is int 1..307200; d.createdBy == auth.uid; d.createdAt == request.time.
```
`ownerEditsItem` `affectedKeys` listesine `photoCount` eklenir (ilan `pending` iken fotoğraf toplu yazımında sayı güncellenir). Mevcut kurallar bozulmaz.

## 6. İstemci mantığı
`PhotoProvider(PhotoRepository, PhotoPicker)`: `busy`, `error`; `Future<PickedPhoto> pick(source)` (hata → Türkçe `errorFor`); `Future<List<ItemPhoto>> load(itemId, count)`; `Future<bool> save(...)` (`busy` guard; hata `dataErrorMessage`). Hata metinleri: denied "Kamera/galeri izni verilmedi.", deniedForever "İzin kapalı. Ayarlardan izin verin.", invalid "Bu dosya bir fotoğraf değil.", tooLarge "Fotoğraf çok büyük; farklı bir fotoğraf deneyin.", unknown "Fotoğraf alınamadı.". `ItemsProvider.lastCreatedId` (yalnız `create` başarısında dolar; formun fotoğraf yazımı için).
`PhotoDraft` (`ChangeNotifier`): `List<PhotoSlot> items`; `add`, `removeAt`, `canAdd` (< 3), `changed` (kayıtlıdan farklı mı).

## 7. Ekranlar
- **S-10 `ItemFormScreen`:** "Fotoğraflar (isteğe bağlı)" bölümü (`PhotosField`): açıklama + `ayırt edici özellik` uyarısı; 3 yuva: dolu → küçük resim + kaldır (×), boş → "Ekle" (en çok 3). Ekle → alt sayfa: **Kamera** / **Galeri**. Düzenlemede mevcut fotoğraflar `load` ile yüklenir. Gönderim: ilan başarılıysa (`create` → `lastCreatedId`; `update` → `existing.id`) ve `draft.changed` ise `save`; başarısızsa kısmi başarı mesajı (§modül 5.4) SnackBar. Foto yazımı sürerken düğmeler kilitli.
- **S-07 `ItemDetailScreen`:** `photoCount > 0` ise `ItemPhotoGallery` (yatay kaydırma, 3'e kadar kart); yüklenirken ince gösterge, hata/boşta gizlenir; dokununca `InteractiveViewer` ile tam ekran.
- **`ItemCard`:** `photoCount > 0` ise küçük kamera simgesi + sayı rozeti.

## 8. Test planı (Firebase'siz/cihazsız; `FakePhotoPicker`, `FakePhotoRepository`)
**Çekirdek:** büyük (3000×2000 gürültülü) görüntü → ≤ 300 KB ve uzun kenar ≤ 1280; küçük görüntü bozulmadan geçer (boyut korunur); bozuk bayt → `null`; sonuç geçerli JPEG; EXIF'siz (giriş EXIF'li kodlanırsa çıkışta yok). **Model:** `fromMap` gidiş-dönüş; bozuk base64/order → `null`. **Provider:** hata çevirisi her `PhotoFailure` için; `save` `busy` guard ve hata; `PhotoDraft` 3 sınırı, kaldırma, `changed`. **Repository sözleşmesi (fake):** yuva/`originalOrder` mantığı (yalnız değişen yazılır, fazlalar silinir) — bu mantık `planPhotoWrites(photos, previousCount)` saf fonksiyonunda test edilir. **Widget:** form ekle (kamera/galeri) → önizleme, 3'te "Ekle" kaybolur, kaldır, izin reddi mesajı + ayarlar, gönderimde `save` çağrısı doğru parametrelerle, düzenlemede mevcut fotoğraflar, kısmi başarısızlık mesajı; detay galeri ve tam ekran; kart rozeti; fotoğrafsız ilan değişmez. **Kurallar (elle, Rules Playground):** [ ] sahibi pending ilana yazar · [ ] başkası reddedilir · [ ] active ilanda sahibi yazamaz · [ ] 4. yuva (`_3`) reddedilir · [ ] 410 000 üzeri veri reddedilir · [ ] misafir active ilan fotoğrafını okur, pending olanı okuyamaz · [ ] moderatör okur/siler. **Cihazda elle:** [ ] iOS/Android kamera ve galeri izin pencereleri · [ ] gerçek fotoğrafın küçültülmesi · [ ] yükleme süresi (3 foto) · [ ] detay galerisi ve tam ekran.

## 9. Kabul kriterleri
Kurallar `--dry-run` ile derlenir; tüm otomatik testler geçer; `flutter analyze` yeni uyarı vermez; fotoğrafsız akışlar ve mevcut testler bozulmaz; kural yayını/cihaz denemesi yapılmadıkça "yayında/denendi" yazılmaz.

## 10. İlişkiler
`items` (form, detay, kart, `photoCount`), `moderation` (inceleme ekranında aynı galeri), `claims-handover` (talep eden ayırt edici özelliği fotoğraftan doğrulamaz: uyarı).

## Süreç kaydı
| Tarih | Olay |
|---|---|
| 2026-12-21 | Kullanıcı isteği: kamera/galeri erişimi, ilana görsel. Karar D-4: Storage teyitsiz ve faturalandırma kapalı → Firestore base64 yedek yöntemi. Prompt v1 yazıldı. |
| 2026-12-21 | Kodlandı. 22 yeni otomatik test; paket toplamı **534** geçti. **Kurallar yalnız derlendi, yayınlanmadı. Kamera/galeri, izin pencereleri ve gerçek fotoğraf küçültme gerçek cihazda denenmedi.** |
| 2026-12-21 | **Testin bulduğu hata (gizlilik):** `shrinkPhoto` çıktısında GPS dahil EXIF silinmiyordu (`bakeOrientation` yönlendirme yoksa aynı nesneyi döndürür, `copyResize`/`encodeJpg` EXIF'i taşır). Kodlamadan önce `work.exif = ExifData()` ile açıkça temizleniyor (PH-4). |
| 2026-12-21 | **Sapmalar:** (1) Kural `create, update` birlikte yazıldı (yuva yeniden yazımı için); prompt §5'te ayrı geçmiyordu. (2) `ItemsProvider.lastCreatedId` eklendi (form, yeni ilan kimliğiyle fotoğraf yazabilsin). (3) Galeri görüntüleri sabit 240×180 `SizedBox` içinde; sabit ölçüsüz `Image` testte 1148 px'e uzayıp lazy listede 2. fotoğrafı kaçırıyordu. (4) `openSettings` için ek paket eklenmedi, `geolocator`'ın `openAppSettings`'i kullanıldı. (5) Android manifest'e izin eklenmedi (sistem seçici). |
| 2026-12-21 | **Bilinen riskler:** Firestore base64 yöntemi 3 foto için ≈1,2 MB yazma/okuma yapar; ilan başına toplam belge boyutu sınırı (1 MiB) fotoğraf belgelerinde yuva başına ≈410 KB ile güvende. Fotoğraf yazımı ilandan sonra ayrı batch'te olduğundan, ağ kopması halinde ilan fotoğrafsız kalabilir (kullanıcıya mesaj gösterilir). Kimlik/kart içerikli görseller teknik olarak engellenmiyor. |
| 2026-12-21 | **Yayınlandı:** `firebase deploy --only firestore --project mobilders-app` başarılı ("released rules", dizinler de). **Dosya bütün olarak yayınlandığından önceden yayınlanmamış `claims-handover` kuralları da canlıya çıktı.** Canlı kural geri okunmadı (kullanılabilir MCP aracı başka projeye bağlıydı); kurallar emülatör/Playground'da denenmedi, gerçek cihazda akış denenmedi. |

# Modül 07 – Fotoğraf: İlana Kamera/Galeriden Görsel (`photos`)

> Durum: **Kodlandı ve otomatik testlerden geçti (2026-12-21); kurallar 2026-12-21'de `mobilders-app`'e YAYINLANDI (emülatörde/Playground'da denenmedi); kamera/galeri gerçek cihazda DENENMEDİ.** Ayrıntılı prompt: [`docs/prompts/photos.md`](../prompts/photos.md).
> Kaynaklar: `02` K-1 (fotoğraf var, ≤ 3, isteğe bağlı) · `03` A-10 (`MediaStore` arayüzü) · `04` §3.8 `item_photos`, D-4.
> Kullanıcı isteği (2026-12-21): "kamera/belge erişimi ekle; kişi ilanına görsel yükleyebilsin."

## 1. Amaç ve kapsam
Kullanıcı ilan verirken/düzenlerken **kameradan çekerek veya galeriden/dosyalardan seçerek** en çok 3 fotoğraf ekler; ilan detayında herkes görür.
- **Kapsam içi:** kamera + galeri seçimi (izin akışı) · istemcide küçültme/sıkıştırma (uzun kenar ≤ 1280 px, ≤ 300 KB, EXIF/konum bilgisi silinir) · `item_photos` koleksiyonu ve kuralları · formda önizleme/kaldırma · detayda galeri + tam ekran görüntüleme · ilanda fotoğraf rozeti.
- **Kapsam dışı:** Firebase Storage (erişim teyitsiz, faturalandırma kapalı; geçiş `PhotoRepository` arayüzü arkasında mümkün) · fotoğraf düzenleme/kırpma · PDF/belge yükleme · mesajlaşmada görsel · fotoğrafta otomatik yüz/kimlik tespiti.

## 2. Karar: depolama yöntemi (D-4)
Storage teyit edilmediği için `04` §3.8'deki **yedek yöntem** uygulanır: sıkıştırılmış JPEG **base64**, `item_photos` belgesinde (`inlineData`). İlan belgesine **gömülmez** (liste sorguları hafif kalsın). Geçiş: ileride Storage açılırsa yalnızca `PhotoRepository` uygulaması değişir (`storagePath` alanı için yer ayrıldı).

## 3. Veri
`item_photos/{itemId}_{order}` — `itemId`, `order` (0–2), `inlineData` (base64, ≤ 410 000 karakter), `sizeBytes` (1–307 200), `createdBy`, `createdAt`. Belge kimliği `itemId_order` olduğundan bir ilanda en çok 3 belge olabilir. `items.photoCount` (0–3) ilanda sayıyı tutar.

## 4. Kurallar (özet; ayrıntı prompt §5)
- **Okuma:** ilan `active` ise herkes (misafir dahil); değilse ilan sahibi ve moderatör/yönetici.
- **Yazma (create/update):** yalnız ilan sahibi, ilan `pending`/`rejected` iken (yani onaydan önce); alan kümesi ve boyut sınırı sabit; kimlik `itemId_order`.
- **Silme:** ilan sahibi (aynı koşul) veya moderatör.
- Onaylanmış (`active`) ilanın fotoğrafı sahibi tarafından değiştirilemez; değiştirmek için ilan düzenlenir ve yeniden onaya gider (mevcut ilan düzenleme davranışıyla tutarlı).

## 5. Davranış
1. Fotoğraf **isteğe bağlıdır**; formda "Fotoğraf ekle (en çok 3)" alanı: **Kamera** / **Galeri** seçeneği, küçük resim önizleme, her birinde kaldır.
2. Kamera/galeri **yalnız kullanıcı düğmeye basınca** açılır. İzin reddi → açıklama; kalıcı redde "Ayarlar'ı aç".
3. Seçilen görüntü **cihazda** küçültülür; 300 KB altına inemiyorsa reddedilir ("Fotoğraf çok büyük/geçersiz").
4. Gönderimde önce ilan, sonra fotoğraflar yazılır. Fotoğraf yazımı başarısız olursa ilan **yine de gönderilmiş** olur; kullanıcıya "İlan gönderildi, fotoğraflar yüklenemedi; ilanı düzenleyerek tekrar ekleyin." denir.
5. Düzenlemede mevcut fotoğraflar önizlenir; kaldırılabilir, yenisi eklenebilir; ilan yeniden onaya gider.
6. Detayda fotoğraflar yatay kaydırılır; dokununca tam ekran (yakınlaştırılabilir). `ItemCard` fotoğraflı ilanda küçük kamera rozeti gösterir.
7. Form uyarısı (`02`): "Eşyanın ayırt edici özelliğini fotoğrafta göstermeyin; talep edenden doğrulama için kullanılacak."

## 6. Gizlilik
Yeniden kodlama **EXIF bilgisini (GPS dahil)** siler. Fotoğraf ilanı gören herkese açıktır; formda kimlik/kart içeren görselleri yüklememesi için uyarı gösterilir.

## 7. Test özeti (plan; ayrıntı prompt §8)
Sıkıştırma çekirdeği (büyük görüntü ≤ 300 KB ve ≤ 1280 px, EXIF silinir, bozuk veri red) · model · `PhotoProvider` (sınır 3, hata çevirileri, kaydetme planı) · form (ekle/kaldır/limit/izin reddi/gönderimde yazım/kısmi başarısızlık) · detay (galeri, tam ekran) · kart rozeti · kurallar elle listesi. **Çalıştırıldı:** `photos_core_test` (10) ve `photos_screens_test` (12) geçti; tüm paket **534 test** geçti, `flutter analyze` yeni uyarı vermedi.

## Uygulama notları
- Kod: `lib/core/photo_compress.dart`, `lib/models/item_photo.dart`, `lib/services/photo_picker.dart`, `lib/repositories/photo_repository.dart`, `lib/providers/photo_provider.dart` (+ `PhotoDraft`), `lib/widgets/{photos_field,item_photo_gallery}.dart`; `ItemFormScreen`, `ItemDetailScreen`, `ItemCard`, `ItemsProvider.lastCreatedId` bağlandı.
- Paketler: `image_picker`, `image` (+ test için `fake_async` önceki modülden). iOS `NSCameraUsageDescription`/`NSPhotoLibraryUsageDescription` eklendi; Android için manifest izni gerekmedi (`image_picker` sistem kamera/galeri arayüzünü kullanır).
- Kurallar: `item_photos` + `ownerEditsItem`'a `photoCount`. **Yalnız `--dry-run` ile derlendi; yayınlanmadı; emülatörde denenmedi.**

## Bilinen sınırlar (şimdiden)
- Base64 yöntemi Storage'dan daha pahalı okuma/yazma bant genişliği kullanır; ≤ 3 × 300 KB ile sınırlıdır.
- İlan listesinde küçük resim **gösterilmez** (liste hafif kalsın); yalnız rozet.
- Kurallar emülatörle test edilmedi; kamera/galeri gerçek cihazda denenmedi (aşağıdaki kayda bakın).
- Kimlik/kart içerikli görsellerin yüklenmesi teknik olarak engellenmez; moderatör incelemesi ve uyarı metnine dayanır.

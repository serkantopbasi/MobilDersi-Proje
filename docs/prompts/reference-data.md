# PROMPT 05 – Referans Veriler: Kategori, İlçe, Mahalle, Teslim Noktası  ·  Sürüm 1

> Üretim sırası: bu prompt → `firestore.rules` → model/repository/provider → ekranlar → testler → "Süreç kaydı".
> Modül özeti: `docs/modules/reference-data.md`. Veri şeması: `docs/04-database-design.md` §3.3–3.6. Önceki: `navigation-dashboard.md`.

## 1. Rol ve bağlam (yapay zekâya verilen talimat)
Sen kıdemli bir Flutter/Firebase geliştiricisisin. **Bulan Var** (Malatya) uygulamasının referans (tanım) verilerini yazıyorsun: ilan formunun ve filtrelerin kullanacağı kategori, ilçe, mahalle ve teslim noktaları. Katmanlar: `models` → `repositories` → `providers` → `screens`; ekran Firestore'a doğrudan erişmez. Yetki **backend'de** (`firestore.rules`) zorunlu kılınır, arayüzdeki gizleme yetki sayılmaz. Metinler Türkçe. Bulduğun hataları süreç kaydına dürüstçe yaz; doğrulanmayanı "doğrulanmadı" diye işaretle.

## 2. Amaç, kapsam, kapsam dışı
**Amaç:** Tanım verilerini güvenle saklamak, tüm giriş yapmış kullanıcılara okutmak, yalnızca yetkili rollere yönettirmek.
**Kapsam içi:** 4 koleksiyon · kurallar · modeller/repository/provider · S-19 Teslim noktaları · S-26 Tanım yönetimi (3 sekme) · yönetim ana ekranı (admin sekmesi) · varsayılan veri yükleme (kategori + ilçe).
**Kapsam dışı:** `role_permissions` ve S-27 (yönetici modülü) · kullanıcı/rol yönetimi · ilan formu (items modülü) · harita/konum · mahalle ve teslim noktası için **uydurma tohum veri** (gerçek kurum adı/adres **yazma**; yönetici girer).

## 3. Veri modelleri (`lib/models/`; hepsi `id` + `fromMap(id, map)` + `toMap()` (id hariç))
| Model | Alanlar (zorunlu *) | Kurallar |
|---|---|---|
| `ItemCategory` | `name`*, `icon`* (anahtar, bkz. §4.4), `order`* (int 0–999), `isActive`* | ad 2–40 |
| `District` | `name`*, `isActive`* | ad 2–40 |
| `Neighborhood` | `name`*, `districtId`*, `isActive`* | ad 2–60; ilçe var olmalı |
| `DropOffPoint` | `name`*, `type`* (`DropOffType`), `districtId`*, `address`*, `workingHours?`, `phone?`, `isActive`* | ad 3–80, adres 5–200, çalışma saati ≤100, telefon ≤20 |
`DropOffType` enum: `municipality` Belediye · `police` Emniyet/Jandarma · `transport` Toplu taşıma · `other` Diğer (bilinmeyen → `other`).
`fromMap` eksik/yanlış tipli alanda **çökmez**: ad `''`, `isActive` false, `order` 999.

## 4. Backend
### 4.1 `firestore.rules` (mevcut dosyaya ekle; varsayılan "hepsi kapalı" kalır)
Yardımcılar: `notBlocked()` (`users/{uid}.isBlocked != true`; alan yoksa engelsiz), `isStr(v,min,max)`.
| Koleksiyon | read | create / update | delete |
|---|---|---|---|
| `categories`, `districts`, `neighborhoods` | giriş yapmış herkes | yalnız **admin** ve `notBlocked()` | **kimse** (pasifleştirilir) |
| `drop_off_points` | giriş yapmış herkes | **moderatör veya admin** ve `notBlocked()` | **kimse** |
Alan doğrulaması (create+update): `keys().hasOnly(izinli)` ve `hasAll(zorunlu)`; tipler ve uzunluklar §3'teki gibi; `neighborhoods.districtId` ve `drop_off_points.districtId` için `exists(/districts/$(id))`; `drop_off_points.type` dört değerden biri; `order` tamsayı 0–999.
**Sapma notu:** `02` §4 matrisi yöneticiye silme (D) veriyordu; iş kayıtları/tanımlar silinmeyip pasifleştirildiği için (`03` A-6) kurallar silmeyi **kapatır**. Matris buna göre güncellenir.
Bilinen sınır: ad **benzersizliğini** kurallar zorlayamaz; istemci kontrol eder (§6).

### 4.2 Repository (`lib/repositories/reference_repository.dart`)
`abstract class ReferenceRepository`: `watchCategories/Districts/Neighborhoods/DropOffPoints() → Stream<List<…>>`; `saveCategory/District/Neighborhood/DropOffPoint(x)` (`id` boşsa yeni belge `add`, doluysa `set`); `seedDefaults() → Future<int>` (yazılan belge sayısı). `FirestoreReferenceRepository` uygular. Zaman damgası gerekmez. Sıralama istemcide yapılır (bileşik dizin gerektirmesin).

### 4.3 Varsayılan veri (`lib/core/reference_seed.dart`)
Belge kimlikleri sabit ve ASCII (idempotent). `seedDefaults` **yalnızca olmayan** kimlikleri yazar (yöneticinin düzenlemesini ezmez); iki `WriteBatch`: önce kategori ve ilçe, sonra teslim noktası (kural ilçenin var olmasını ister).
- **Kategoriler** (sıra, kimlik, ad, ikon anahtarı): 1 `cuzdan` Cüzdan `wallet` · 2 `telefon` Telefon `phone` · 3 `anahtar` Anahtar `key` · 4 `canta` Çanta `bag` · 5 `evrak` Kimlik ve evrak `document` · 6 `elektronik` Elektronik `devices` · 7 `giyim` Giyim ve aksesuar `clothes` · 8 `evcil` Evcil hayvan `pets` · 9 `diger` Diğer `other`.
- **İlçeler (Malatya, 13)**: Battalgazi, Yeşilyurt, Akçadağ, Arapgir, Arguvan, Darende, Doğanşehir, Doğanyol, Hekimhan, Kale, Kuluncak, Pütürge, Yazıhan. Kimlik = küçük harf ASCII. Kaynak: `docs/modules/reference-data.md` "Gerçek veri".
- **Teslim noktası (4, hepsi pasif):** Battalgazi, Yeşilyurt, Büyükşehir belediyeleri ve MOTAŞ. Onay penceresi teyit edip etkinleştirmeyi söyler.
- **Mahalle (719):** `lib/core/neighborhood_seed.dart` (üretilmiş), kimlik `{ilçe}-{ad}` ASCII; 400'lük toplu yazım, her parça günlüklü.

### 4.4 Kategori ikonları (`lib/core/category_icons.dart`)
`IconData categoryIcon(String key)`: wallet→`account_balance_wallet_outlined`, phone→`smartphone`, key→`vpn_key_outlined`, bag→`work_outline`, document→`description_outlined`, devices→`devices_other`, clothes→`checkroom`, pets→`pets`, other ve bilinmeyen→`category_outlined`. `categoryIconKeys` listesi form seçicisinde kullanılır.

## 5. İstemci durum yönetimi — `ReferenceProvider`
- Kurucu: `ReferenceProvider(ReferenceRepository)`. `start()` dört akışa abone olur (zaten abone ise tekrar etmez); `stop()` iptal eder ve listeleri boşaltır. `ReferenceScope` widget'ı (`lib/widgets/reference_scope.dart`) `initState`'te `start`, `dispose`'ta `stop` çağırır; `AuthGate` yalnızca giriş yapmış, engelsiz kullanıcıya `ReferenceScope(child: AppShell())` verir.
- Alanlar: `categories`, `districts`, `neighborhoods`, `dropOffPoints` (sıralı: kategori `order` sonra ad; diğerleri Türkçe ad sırası), `loading` (dört akıştan biri henüz gelmediyse true), `error`, `busy`.
- Türetilenler: `activeCategories`, `activeDistricts`, `neighborhoodsOf(districtId, {onlyActive})`, `districtName(id)` (bulunamazsa "—"), `categoryName(id)`.
- Yazma: `saveCategory/District/Neighborhood/DropOffPoint(x) → Future<bool>`, `seedDefaults() → Future<int?>`. `busy` guard'ı (çift dokunuş yok sayılır), hata → `error` (Türkçe), başarı → `true`.
- **Ad benzersizliği (istemci):** aynı koleksiyonda (mahallede aynı ilçede) büyük/küçük harf ve Türkçe `İ/ı` farkı gözetmeden aynı ad varsa (kendisi hariç) kaydetmeden `error = 'Bu ad zaten kayıtlı.'` ve `false`.
- Hata çevirisi `lib/core/data_errors.dart` → `dataErrorMessage(Object)`: `permission-denied` → "Bu işlem için yetkiniz yok." · `unavailable`/`network` → "İnternet bağlantısı yok. Bağlantınızı kontrol edin." · diğer → "Beklenmeyen bir hata oluştu. Lütfen tekrar deneyin." (ayrıntı sızdırma).
- Doğrulayıcılar `lib/core/reference_validators.dart`: `validateRefName(v,{min,max,label})`, `validateAddress`, `validateWorkingHours`, `validatePhone` (boş geçerli; rakam, boşluk, `+ ( ) -` ve 7–20 karakter). Hepsi `normalizeName` ile kırpar.

## 6. Ekranlar
> **Görünüm güncellemesi (2026-12-20):** S-19'un görünümü [`dropoff-redesign.md`](dropoff-redesign.md) ile yenilendi (tanıtım şeridi, ilçe çipleri, türe göre kartlar, yeni detay sayfası). Aşağıdaki davranış/yetki kuralları geçerlidir; ilçe filtresi artık çiplerle yapılır.

### 6.1 S-19 `DropOffPointsScreen` (tüm roller; `lib/screens/reference/drop_off_points_screen.dart`)
Başlık "Teslim noktaları". Üstte ilçe filtresi (`DropdownButton`: "Tüm ilçeler" + aktif ilçeler). Liste kartı: ad, tür çipi, ilçe adı, adres (2 satır). Dokunma → alt sayfa: tam adres, çalışma saati, telefon (yoksa satır gizli). **Yönetebilen (moderatör/admin)** ek olarak: "＋ Ekle" FAB, kartta "Düzenle" ve pasif noktaları "Pasif" çipiyle görür; diğerleri yalnız aktifleri görür. Dört durum: yükleniyor (`CircularProgressIndicator`) · boş ("Henüz teslim noktası eklenmedi." + yönetebilene "Nokta ekle") · hata (`ErrorBanner` + "Yeniden dene" = `start()` tekrar) · dolu.
### 6.2 `DropOffPointFormScreen` (ekle/düzenle)
Alanlar sırayla: Ad, Tür (açılır liste), İlçe (aktif ilçeler; düzenlemede pasifse de mevcut değeri gösterir), Adres (çok satır), Çalışma saatleri (isteğe bağlı), Telefon (isteğe bağlı, `TextInputType.phone`), Aktif (Switch). Alan başına `autovalidateMode: onUserInteraction` (Form düzeyinde **değil**). Kaydet: doğrula → ilk hatalı alana odak → `busy` iken buton kilitli ve gösterge → başarıda `Navigator.pop`, hata `ErrorBanner`. Kaydedilmemiş değişiklikle geri → onay penceresi ("Değişiklikler silinecek").
### 6.3 S-26 `ReferenceManagementScreen` (yalnız admin; `RoleGuard` ile sarılı)
`TabBar`: Kategoriler · İlçeler · Mahalleler. Her sekmede liste: ad, (kategori: ikon + sıra; mahalle: ilçe adı), **aktif Switch** (dokununca anında kaydeder, hata → SnackBar), düzenle ikonu, sağ altta FAB "Ekle". Ekleme/düzenleme `AlertDialog` formu (ad; kategoride ikon seçici + sıra; mahallede ilçe seçici). Mahalle sekmesinde ilçe filtresi. Boş durumlar ve "varsayılanları yükle" önerisi: **AppBar menüsü → "Varsayılan verileri yükle"** → onay penceresi ("9 kategori ve Malatya'nın 13 ilçesi eklenecek; olanlar değişmez. İlçe listesini resmî kaynakla doğruladınız mı?") → `seedDefaults` → SnackBar "N kayıt eklendi" (0 ise "Zaten yüklü").
### 6.4 `AdminHubScreen` (admin sekmesi; `lib/screens/admin/admin_hub_screen.dart`)
`ComingSoonScreen` yerine: başlık "Yönetim"; kartlar: **Tanımlar** (→ S-26), Kullanıcılar, Roller, Raporlar, İşlem günlüğü, Ayarlar (hepsi "yakında" SnackBar). `AppShell` admin sekmesinde bunu gösterir.
### 6.5 Gezinti değişiklikleri
Ana sayfa (`DashboardScreen`) **her role** "Teslim noktaları" kartı ekler (→ `Navigator.push(DropOffPointsScreen)`); admin "Tanımlar" kartı admin sekmesini açmaya devam eder. Moderatör, teslim noktalarını S-19'dan yönetir (moderasyon sekmesi hâlâ yer tutucu).

## 7. Güvenlik ve tehdit modeli
| Tehdit | Önlem |
|---|---|
| Normal kullanıcı tanım yazar | Kural: yalnız admin (teslim noktasında moderatör+admin) |
| Engellenmiş yönetici/moderatör yazar | Kural: `notBlocked()` |
| Alan şişirme / yanlış tip | Kural: `hasOnly/hasAll`, tip ve uzunluk |
| Var olmayan ilçeye bağlama | Kural: `exists()` |
| Silinen tanım ilanları yetim bırakır | Silme kapalı; pasifleştirme |
| Girişsiz okuma | **Açıldı (2026-12-20):** kural `allow read: if true` (misafir erişimi, `guest-access.md` §3); **yayınlandı** |
Kurallar **emülatörle test edilmedi**; elle kontrol listesi §9'da.

## 8. Erişilebilirlik ve kenar durumlar
Switch ve ikon butonlarında `tooltip`/`Semantics`; Türkçe karakterli ad sıralaması (`ç ğ ı ö ş ü`) için karşılaştırma `tr` kurallarına yakın (`İ→i`, `I→ı` küçültme). Pasif ilçedeki mahalle ilan formunda gösterilmez. Aynı anda iki yönetici düzenlerse son yazan kazanır (kabul edilen sınır). Çevrimdışıysa yazma hata verir, liste önbellekten gelir.

## 9. Test planı (Firebase'siz; `FakeReferenceRepository`)
**Birim:** `reference_models_test` — M-1 `fromMap`/`toMap` gidiş-dönüş (4 model) · M-2 eksik/yanlış tip çökmeden varsayılan · M-3 `DropOffType` bilinmeyen→other. `reference_validators_test` — V-1 ad sınırları (1/2/40/41) · V-2 adres · V-3 telefon (boş geçerli, harf geçersiz, 6/7/20/21) · V-4 çalışma saati ≤100. `data_errors_test` — E-1…E-3. `category_icons_test` — I-1 bilinen/bilinmeyen anahtar.
**Provider (`reference_provider_test`):** P-1 `start` ile listeler dolar ve sıralanır (Türkçe ad, kategori order) · P-2 `loading` dört akış gelene dek true · P-3 akış hatası → `error` · P-4 `stop` listeleri boşaltır · P-5 `neighborhoodsOf` ilçe ve aktiflik filtresi · P-6 tekrarlı ad (farklı büyük/küçük, `İ`) reddedilir; mahallede farklı ilçede aynı ad **kabul** · P-7 düzenlemede kendi adı çakışma sayılmaz · P-8 `busy` iken ikinci kayıt yok sayılır · P-9 repo `permission-denied` → yetki mesajı, `false` · P-10 `seedDefaults` sayıyı döndürür.
**Widget:** `drop_off_points_screen_test` — D-1 yükleniyor · D-2 boş (user: ekle yok; moderatör: "Nokta ekle") · D-3 hata + yeniden dene · D-4 dolu; user pasifi görmez, moderatör "Pasif" çipiyle görür · D-5 ilçe filtresi · D-6 karta dokununca detay · D-7 user'da FAB yok, moderatörde var. `drop_off_point_form_test` — F-1 boş gönder: zorunlu alan hataları, istek yok · F-2 geçerli gönderim doğru nesneyi yazar (kırpılmış) · F-3 `busy` kilidi · F-4 hata bandı · F-5 kirli formla geri → onay penceresi. `reference_management_test` — T-1 üç sekme · T-2 Switch `saveX`'i `isActive` değişmiş nesneyle çağırır · T-3 ekleme dialogu (kategori: ikon+sıra) · T-4 mahalle sekmesi ilçe adını gösterir ve filtreler · T-5 seed menüsü onay → sayı SnackBar · T-6 normal kullanıcıya `RoleGuard` "erişim izniniz yok". `admin_hub_test` — H-1 kartlar, "Tanımlar" S-26'ya götürür. `dashboard` — "Teslim noktaları" kartı her rolde var ve S-19'u açar. **Metin ölçeği 2.0** taşma testi: S-19 ve S-26.
**Cihazda elle (işaretsiz kalır):** [ ] kurallar yayınlandı ve admin dışı yazma reddediliyor (konsol/Rules Playground) · [ ] admin seed yükler, listeler dolar · [ ] user yazamaz (Rules Playground ile) · [ ] moderatör teslim noktası ekler · [ ] Türkçe sıralama · [ ] koyu tema.

## 10. Kabul kriterleri
Kurallar `firebase_validate_security_rules` ile geçerli; tüm otomatik testler geçiyor (önceki 93 dahil); `flutter analyze` temiz; ekranlar dört durumu gösteriyor; doküman durumu ve süreç kaydı gerçeği yansıtıyor (kurallar yayınlanmadıysa **"yayınlanmadı"** yazıyor).

## 11. Diğer modüllerle ilişki
`items` modülü kategori/ilçe/mahalle seçicilerini `ReferenceProvider`'dan okur ve `categoryName/districtName` denormalize alanlarını buradaki adlardan türetir. `claims-handover` teslim noktasını `DropOffPointsScreen`/`ReferenceProvider`'dan seçer. `admin` modülü `role_permissions` ve kullanıcı/rol yönetimini ekler; `AdminHubScreen` kartları onlara bağlanır. `RoleAccessSource` Firestore uygulaması `role_permissions` ile birlikte gelir.

## Süreç kaydı (PDD izlenebilirliği)
| Tarih | Olay |
|---|---|
| 2026-12-17 | Prompt v1 yazıldı. Kapsam kararı: `role_permissions` bu modülden çıkarıldı, yönetici modülüne taşındı. |
| 2026-12-17 | `firestore.rules` yazıldı; `firebase_validate_security_rules` ile **sözdizimi geçerli**. **Firebase'e yayınlanmadı** (kullanıcı onayı bekliyor). Emülatörle/Rules Playground ile test edilmedi. |
| 2026-12-17 | Kod yazıldı: modeller, `reference_validators`, `data_errors`, `turkish`, `category_icons`, `reference_seed`, `ReferenceRepository` (+Firestore uygulaması), `ReferenceProvider`, `ReferenceScope`, `DropOffPointsScreen`, `DropOffPointFormScreen`, `ReferenceManagementScreen`, `AdminHubScreen`; `main.dart` `MultiProvider` + `ReferenceScope`; ana sayfaya "Teslim noktaları" kartı. |
| 2026-12-17 | **Sapma 1:** `Category` modeli Flutter'in `Category` sınıfıyla çakıştığı için **`ItemCategory`** adını aldı (analiz hatası). |
| 2026-12-17 | **Sapma 2:** Türkçe ad karşılaştırma/sıralama için prompt'ta olmayan `lib/core/turkish.dart` (`trLower`, `compareTr`, `nameKey`) eklendi; `ReferenceProvider.start()` build sırasında çağrılabildiği için `notifyListeners` çağırmaz (`loading` türetilir). |
| 2026-12-17 | **Testin bulduğu hata (F-5):** `DropOffPointFormScreen`'de `_dirty` `setState` olmadan değiştiği için `PopScope.canPop` eski kalıyor, "Değişiklikler silinecek" uyarısı **hiç çıkmıyordu**. Kirlenme artık `setState` ile bildiriliyor. |
| 2026-12-17 | **Kurallar `mobilders-app` projesine yayınlandı** ve canlı kurallar geri okunup dosyayla karşılaştırıldı (aynı). İlk deneme geçersiz hedefle (`firestore:rules`) yapıldı: araç "başarılı" dedi ama **hiçbir şey yayınlanmadı**; ayrıca araç yanlış projeye (`online-game-app-b1d3f`) bakıyordu, o projeye yazılmadı (kuralları değişmedi). Etkin proje `mobilders-app` yapıldı, hedef `firestore` kullanıldı. Çıkarım: deploy sonrası canlı kuralı geri okumak şart. |
| 2026-12-17 | Test: **148 test geçti** (önceki 93 + 55 yeni), `flutter analyze` temiz. **Cihazda ve gerçek Firestore'da denenmedi.** |
| 2026-12-20 | S-19 görünümü `dropoff-redesign.md` ile yenilendi; ilçe filtresi açılır menüden çiplere geçti (D-5 uyarlandı). Yetki/veri değişmedi. |

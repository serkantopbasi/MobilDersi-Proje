# PROMPT 06 – İlanlar: Verme, Listeleme, Detay, İlanlarım ve Onay Kuyruğu  ·  Sürüm 1

> Üretim sırası: bu prompt → `firestore.rules` + dizin dosyası → model/repository/provider → ekranlar → testler → "Süreç kaydı".
> Modül özeti: `docs/modules/items.md`. Veri: `docs/04-database-design.md` §3.7. Önceki: `reference-data.md`.

## 1. Rol ve bağlam (yapay zekâya verilen talimat)
Sen kıdemli bir Flutter/Firebase geliştiricisisin. **Bulan Var** uygulamasının çekirdeğini, kayıp ve bulunan eşya **ilanlarını** yazıyorsun. Katmanlar `models → repositories → providers → screens`; ekran Firestore'a doğrudan erişmez. Yetki **backend'de** (`firestore.rules`) zorunlu kılınır. Metinler Türkçe. Doğrulanmayanı "doğrulanmadı" diye işaretle, testlerde bulduğun hataları süreç kaydına yaz.

## 2. Amaç, kapsam, kapsam dışı
**Kapsam içi:** `items` koleksiyonu + kurallar + 2 dizin · ilan verme/düzenleme (S-10) · yayındaki ilan listesi, arama ve filtre (S-06) · ilan detayı (S-07) · İlanlarım (S-11) · **moderatörün onay/ret kuyruğu** (S-21, yalnızca onayla/reddet; onay olmadan ilan görünmez) · sahibin ilanı kapatması/silmesi.
**Kapsam dışı (sonraki modüller):** fotoğraf (`photoCount` şimdilik hep 0; `MediaStore` kararı bekliyor) · talep, eşleşme, teslim · şikayet, favori · `audit_logs` (onay/ret kayıtları şimdilik **günlüğe yazılmaz**) · `removed`/`matched`/`returned`/`expired` durum yazımları · sayfalama (ilk 200 yayın) · push.

## 3. Veri modeli (`lib/models/item.dart`)
`enum ItemType { lost, found }` (etiket: Kayıp / Bulunan). `enum ItemStatus { pending, active, matched, returned, closed, rejected, removed, expired, underReview }` — Firestore değerleri: `pending, active, matched, returned, closed, rejected, removed, expired, under_review`; bilinmeyen → `removed` (güvenli, gizli). Etiketler/renk rolleri `docs/05` §6.
`Item`: `id, type, status, title, description, categoryId, categoryName, districtId, districtName, neighborhoodId?, eventDate (DateTime), currentLocationNote?, keywords (List<String>), photoCount, reportCount, rejectionReason?, expiresAt, reviewedBy?, createdBy, createdAt?, updatedAt?`. `fromMap` eksik/yanlış tipli alanda çökmez (ad `''`, tarih epoch, liste boş). Yardımcılar: `isExpired(now)` (`expiresAt` geçmiş), `isOwnedBy(uid)`.
`ItemDraft` (formdan): `type, title, description, categoryId, categoryName, districtId, districtName, neighborhoodId?, eventDate, currentLocationNote?`.

## 4. Backend
### 4.1 Kurallar (`items/{id}`; `docs/04` §3.7'ye `reviewedBy` alanı eklenir)
| İşlem | Kim | Koşul |
|---|---|---|
| read | giriş yapmış | `status == 'active'` **veya** kendi ilanı **veya** moderatör/admin |
| create | `user`, `moderator`, `admin` (`viewer` **hayır**), engelsiz | `createdBy == uid`; `status == 'pending'`; `reportCount == 0`; `createdAt == updatedAt == request.time`; yalnız izinli alanlar; `rejectionReason`/`reviewedBy` yok; içerik doğrulaması (aşağıda) |
| update — sahibi düzenler | ilan sahibi | eski durum `pending` veya `rejected`, yeni durum `pending`; değişen alanlar yalnız içerik alanları + `status, updatedAt, rejectionReason`; `type`, `createdBy`, `createdAt`, `reportCount`, `reviewedBy` değişmez; içerik yeniden doğrulanır |
| update — sahibi kapatır | ilan sahibi | `active → closed`; yalnız `status, updatedAt` değişir |
| update — onay | moderatör/admin | `pending → active`; yalnız `status, expiresAt, reviewedBy, updatedAt`; `reviewedBy == uid`; `expiresAt` şimdiden sonra ve ≤ 365 gün |
| update — ret | moderatör/admin | `pending → rejected`; yalnız `status, rejectionReason, reviewedBy, updatedAt`; gerekçe 3–300 karakter |
| delete | ilan sahibi | yalnız `pending` veya `rejected` |
**İçerik doğrulaması:** `type ∈ {lost, found}`; başlık 3–80; açıklama 10–1000; `categoryId`/`districtId` **var ve aktif** (`get`), adları 1–40 karakter; `neighborhoodId` varsa var olmalı; `currentLocationNote` ≤ 200; `eventDate` zaman damgası, **gelecekte değil**, en çok 365 gün öncesi; `keywords` liste ≤ 30; `photoCount` 0–3; `expiresAt` zaman damgası. Tüm yazmalarda `notBlocked()`.
**Bilinen sınırlar:** (a) "en çok 5 onay bekleyen ilan" ve (b) ad/anahtar kelimenin başlık-açıklamayla tutarlılığı **yalnız istemcide** denetlenir; (c) moderatör **kendi** ilanını da onaylayabilir (tek hesapla deneme kolaylığı için bilerek engellenmedi; sonraki sürümde karar); (d) eşleşme/talep sonrası durumlar bu modülün kurallarında yok.
### 4.2 Dizinler (`firestore.indexes.json`, `firebase.json`'a eklenir)
`items`: `(status ASC, createdAt DESC)` — yayın listesi ve onay kuyruğu; `(createdBy ASC, createdAt DESC)` — ilanlarım. **Dizinler yayınlanmadan sorgular `failed-precondition` hatası verir.**
### 4.3 Repository (`lib/repositories/item_repository.dart`)
`abstract class ItemRepository`: `watchActive()` (`status == active`, `orderBy createdAt desc`, `limit 200`) · `watchMine(uid)` (`createdBy == uid`, `orderBy createdAt desc`) · `watchPending()` · `create(ItemDraft, uid, keywords, expiresAt) → Future<String>` (yeni kimlik) · `update(id, ItemDraft, keywords)` (durumu `pending`, `rejectionReason` silinir) · `close(id)` · `delete(id)` · `approve(id, reviewerUid, expiresAt)` · `reject(id, reviewerUid, reason)`. `createdAt/updatedAt` = `FieldValue.serverTimestamp()`. `FirestoreItemRepository` uygular.

## 5. İstemci mantığı
- **`core/keywords.dart` `buildKeywords(title, description)`:** `trLower`, harf/rakam olmayanlarda böl, ≥ 3 karakter, tekil, başlıktakiler önce, **en çok 30**.
- **`core/sensitive_data.dart` `containsSensitiveData(text)`:** boşluk/tire/parantezle gruplu rakam dizilerinde: 11 hane (T.C. kimlik no veya `0` ile başlayan telefon), `5` ile başlayan 10 hane (başında 0 olmayan cep), `90` ile başlayan 12 hane (`+90` telefon), 13–19 hane (kart); ayrıca `TR` + 24 hane IBAN. Açıklamada veya konum notunda bulunursa **hata**: "Kimlik, kart, IBAN veya telefon numarası yazmayın." (telefon: `docs/02` §5.2). Masum sayılar (tarih, 4–9 haneli seri no, adet) geçer.
- **`ItemsProvider(repo, {now})`**: `start(uid, isStaff)` / `stop()`. Listeler: `activeItems` (süresi geçenler **gizlenir**), `myItems`, `pendingItems` (yalnız `isStaff` ise; en eski önce). `loading`, `error`, `busy`.
  Filtre durumu: `filterType`, `categoryId?`, `districtId?`, `query`. `filtered(type)`: tür + kategori + ilçe + **metin** (başlık, açıklama, kategori/ilçe adı; `nameKey` ile Türkçe duyarsız; her sözcük bulunmalı).
  İşlemler (hepsi `Future<bool>`, `busy` guard, hata → Türkçe `error`): `create(draft, uid)` (kontroller: kategori ve ilçe seçili, **bekleyen ilan sayısı < 5** → "En fazla 5 onay bekleyen ilanınız olabilir.", hassas veri, başlık/açıklama uzunluğu, tarih aralığı), `update(id, draft)`, `close(id)`, `delete(id)`, `approve(id, reviewerUid)`, `reject(id, reviewerUid, reason)`. `expiresAt = now + 60 gün` (`AppConstants.itemValidityDays`; `app_settings` gelince buradan okunur). `byId(id)`.
- **`ItemsScope`** (`lib/widgets/items_scope.dart`): `AuthProvider` profiline göre `start`; kullanıcı/yetki değişirse yeniden başlatır; kalkınca `stop`; **oturum yoksa `startGuest()`** (yalnız `active` akışı, `guest-access.md` §4.3). `AuthGate` → `ReferenceScope(child: ItemsScope(child: AppShell()))`.
- Doğrulayıcılar `core/item_validators.dart`: `validateItemTitle` (3–80), `validateItemDescription` (10–1000 + hassas veri), `validateLocationNote` (≤200), `validateEventDate(DateTime?, now)`, `validateRejectionReason` (3–300).

## 6. Ekranlar
### 6.1 S-06 `ItemsScreen` (İlanlar sekmesi, tüm roller)
Üstte `TabBar` **Kayıp | Bulunan**; arama alanı (temizle düğmesi) ve **Filtre** düğmesi (alt sayfa: kategori, ilçe, "Temizle"; seçili filtre sayısı rozet). Kart `ItemCard`: renkli kategori ikon kutusu, **tür etiketi (Kayıp/Bulunan)**, başlık, `konum ikonu + İlçe · tarih`, açıklamanın ilk satırı, sağda ok (görünüm: `prompts/visual-design.md` §4). Dört durum (yükleniyor, boş: "Bu filtreyle ilan bulunamadı" + filtre varsa "Filtreleri temizle" / hiç ilan yoksa "Henüz ilan yok", hata + yeniden dene, dolu). Kayıp/Bulunan sayıları sekme etiketinde parantezle.
### 6.2 S-07 `ItemDetailScreen`
Başlık, tür ve **durum rozeti** (`StatusChip`: renk + metin), kategori, ilçe/mahalle, olay tarihi, açıklama, (bulunanda) "Eşya şu an nerede" notu, yayın tarihi, geçerlilik bitişi. `rejected` ise ret gerekçesi vurgulu. Eylemler role/duruma göre: **sahip** `pending/rejected` → "Düzenle", "Sil" (onay penceresi); `active` → "İlanı kapat" (onay penceresi); **moderatör/admin** ve `pending` → "Onayla", "Reddet" (gerekçe alt sayfası). "Talep et", "Şikayet et", "Favori" bu modülde **yok**. Kaynak: `byId` canlı; ilan bulunamazsa "İlan bulunamadı" durumu.
### 6.3 S-10 `ItemFormScreen`
Sekme olarak (`create`) ve düzenleme için push. Alanlar: **Tür** (`SegmentedButton` Kayıp/Buldum; düzenlemede kilitli), Başlık, Kategori (aktif kategoriler), İlçe (aktif), Mahalle (seçilen ilçenin aktif mahalleleri; isteğe bağlı; ilçe değişince sıfırlanır), Olay tarihi (`showDatePicker`, ileri tarih seçilemez), Açıklama, [Bulunan ise] "Eşya şu an nerede? (isteğe bağlı)". Üstte sabit uyarı kutusu: "Kimlik, kart, IBAN veya telefon numarası yazmayın. Eşyanın ayırt edici bir özelliğini açıklamada göstermeyin; talep edenden doğrulama için kullanılacak." Alan başına `autovalidateMode`; ilk hatalı alana odak; `busy` iken kilit; başarıda: sekme formu **temizler** ve SnackBar "İlanınız onaya gönderildi." + İlanlarım'a geçiş önerisi; düzenlemede `pop`. Referans veri yoksa (kategori/ilçe boş) "Önce yönetici tanımları yüklemeli" durumu. Kirli form çıkışında onay (push edilmişse; `setState` ile kirlenme bildirimi).
### 6.4 S-11 `MyItemsScreen`
Tüm durumlar listelenir, durum rozetiyle; `pending` sayacı üstte ("Onay bekleyen: n/5"); karta dokununca detay. Dashboard "İlanlarım" kartıyla açılır (user, moderator, admin).
### 6.5 S-21 `ModerationScreen` (Moderasyon sekmesi, moderatör/admin; `RoleGuard`)
Onay bekleyen ilanlar (en eski önce), kartta tür/başlık/kategori/ilçe/gönderilme zamanı; kart → detay (onayla/reddet). Boş: "Onay bekleyen ilan yok." Yönetim ana ekranına "Onay bekleyen ilanlar" kartı eklenir; moderatörün Moderasyon sekmesi bu ekrandır (yer tutucu kalkar).
### 6.6 Gezinti
`items` sekmesi → `ItemsScreen`; `create` sekmesi → `ItemFormScreen`; `moderation` → `ModerationScreen`. Ana sayfa: user/moderator/admin'e "İlanlarım" kartı. Yeni bileşenler: `ItemCard`, `StatusChip`.

## 7. Güvenlik ve tehdit modeli
Başkası adına ilan (kural: `createdBy == uid`) · `viewer` ilan veremez (kural: rol) · kendini onaylatma/durum atlama (kural: yalnız moderatör `pending → active/rejected`, kullanıcı `status`'ü yalnız `pending`/`closed` yapabilir) · yayındaki ilanı onaysız değiştirme (kural: sahibi yalnız `pending/rejected` düzenler) · hassas veri (istemci doğrulaması + moderatör incelemesi; **kural zorlayamaz**) · spam (istemci 5 bekleyen sınırı; **kural zorlayamaz**) · başkasının bekleyen ilanını okuma (kural: read).

## 8. Erişilebilirlik ve kenar durumlar
Durum rozeti yalnız renk değil metin taşır; kartlar `Semantics` etiketli; %200 yazıda taşma yok. Süresi geçen yayın ilanı listede **gizlenir**, ilanlarımda "Süresi doldu" etiketiyle görünür (kalıcı durum yazımı sonraki modül). Referans veri silinmiş/pasifse eski ilan adını (denormalize) gösterir. Aynı anda moderatör onay verirken sahibi düzenlerse son yazan kazanır; kurallar durum geçişini zorlar.

## 9. Test planı (Firebase'siz; `FakeItemRepository`)
**Birim:** `item_model_test` — gidiş-dönüş, bilinmeyen durum→`removed`, bozuk veri çökmez, `isExpired`. `keywords_test` — Türkçe küçültme, <3 karakter atılır, tekil, ≤30, başlık önce. `sensitive_data_test` — 11 hane, gruplu kart, IBAN, tarih/telefon gibi masum sayılar **geçer**. `item_validators_test` — sınırlar (başlık 2/3/80/81, açıklama 9/10/1000/1001, tarih gelecek/366 gün/sınır).
**Provider (`items_provider_test`):** süresi geçen yayın gizlenir; `filtered` tür+kategori+ilçe+metin (Türkçe `İ/ı`); `pendingItems` yalnız staff için ve en eski önce; `create` — 5 bekleyen sınırı, kategori/ilçe zorunlu, hassas veri reddi, başarıda repo çağrısı (anahtar kelime, `expiresAt = now+60g`); `busy` guard; `permission-denied` → yetki mesajı; `approve/reject` argümanları; `reject` kısa gerekçe reddedilir; `stop` temizler.
**Widget:** `items_screen_test` (4 durum, sekme ayrımı ve sayıları, arama, filtre alt sayfası ve rozet, karta dokununca detay), `item_form_test` (boş gönder hataları, tarih ileri seçilemez, ilçe değişince mahalle sıfırlanır, bulunan ise konum alanı görünür/kayıpta yok, hassas veri hatası, geçerli gönderim doğru `ItemDraft`, düzenlemede tür kilitli, referans veri yoksa uyarı), `item_detail_test` (rol × durum eylem matrisi: sahip pending/rejected/active, moderatör pending, başkası; ret gerekçesi; bulunamadı), `my_items_test` (rozetler, sayaç), `moderation_screen_test` (kuyruk, en eski önce, boş, `RoleGuard`), `status_chip_test`. Dashboard "İlanlarım" kartı rol testi. **%200 yazı** taşma testleri.
**Cihazda elle (işaretsiz kalır):** [ ] dizinler ve kurallar yayında · [ ] user ilan verir → moderatör onaylar → listede görünür · [ ] ret + gerekçe + düzenleyip yeniden gönder · [ ] viewer ilan veremez (sekme yok; kural testi) · [ ] bekleyen ilanı başka kullanıcı göremez · [ ] arama/filtre · [ ] koyu tema.

## 10. Kabul kriterleri
`firebase_validate_security_rules` geçerli; tüm otomatik testler geçiyor (önceki 148 dahil); `flutter analyze` temiz; ekranlar dört durumu gösteriyor; kurallar ve dizinler **yayınlanıp canlı kural geri okunmadan** "yayında" yazılmaz.

## 11. Diğer modüllerle ilişki
`reference-data`: kategori/ilçe/mahalle seçicileri. `photos` (sonra): `photoCount` ve `item_photos`. `claims-handover`: `found` ilanında talep, `matched/returned` geçişleri ve kuralları. `moderation` (sonra): `removed`, şikayet kuyruğu, `audit_logs`. `reports`: `reportCount`, `under_review`. `messaging-notifications`: onay/ret bildirimi.

## Süreç kaydı (PDD izlenebilirliği)
| Tarih | Olay |
|---|---|
| 2026-12-17 | Prompt v1 yazıldı. Kapsam kararı: onay/ret kuyruğu (S-21) bu modüle alındı; fotoğraf ve `audit_logs` sonraya. |
| 2026-12-17 | `firestore.rules` (items), `firestore.indexes.json` (2 dizin) ve `firebase.json` yazıldı; `firebase_validate_security_rules` ile **sözdizimi geçerli**. **Yayınlanmadı.** Rules Playground/emülatörle test edilmedi. |
| 2026-12-20 | **Görsel yenileme:** `ItemCard` (ikon kutusu + tür etiketi + ok), `StatusChip` (köşe 10, w600), `ItemsScreen` (hap arama, hap sekme) yeniden biçimlendi; davranış ve metinler aynı. Ayrıntı: `prompts/visual-design.md`. |
| 2026-12-17 | Kod: `Item/ItemDraft`, `buildKeywords`, `containsSensitiveData`, `item_validators`, `ItemRepository` (+Firestore), `ItemsProvider`, `ItemsScope`, `ItemCard`, `StatusChip`, `ItemsScreen`, `ItemDetailScreen`, `ItemFormScreen`, `MyItemsScreen`, `ModerationScreen`; `AppShell`, `main.dart`, ana sayfa ve yönetim ekranı bağlandı. |
| 2026-12-17 | **Sapma 1 (kendi tespitim):** hassas veri denetimi prompt'ta "kimlik/kart/IBAN" idi; 11 haneli denetim `0` ile başlayan telefonu da kimlik diye işaretleyecekti ve `docs/02` §5.2 telefonu da yasaklıyor. Denetim telefonları (05xx, 5xx, +90) açıkça kapsayacak şekilde yeniden yazıldı; mesaj "Kimlik, kart, IBAN veya telefon numarası yazmayın." oldu. |
| 2026-12-17 | **Sapma 2:** `ItemsProvider.start` build sırasında çağrılabildiği için `notifyListeners` çağırmaz (`loading` türetilir); `failed-precondition` (eksik dizin) için Türkçe mesaj eklendi. |
| 2026-12-17 | **Testin bulduğu gerçek hata:** mahalle açılır listesi dar ekranda 23 px taşıyordu (`RenderFlex overflow`). Tüm uygulamadaki 11 `DropdownButtonFormField`'a `isExpanded: true` eklendi (referans veri formları dahil, aynı gizli risk vardı). |
| 2026-12-17 | Test hatası (kod değil): "ile" 3 harfli olduğu için anahtar kelime sayılıyor; testin beklentisi düzeltildi. |
| 2026-12-17 | Test: **242 test geçti** (önceki 148 + 94 yeni), `flutter analyze` temiz. **Cihazda ve gerçek Firestore'da denenmedi; kurallar yayında değil.** |
| 2026-12-19 | **Kurallar ve 2 dizin `mobilders-app` projesine yayınlandı** (`firebase deploy --only firestore`; hedef proje `android/app/google-services.json` ile eşleştirildi). Kurallar derlendi, dizinler başarıyla gönderildi. Dizinlerin oluşması birkaç dakika sürebilir. Emülatör/Rules Playground ile **hâlâ test edilmedi**; §9 cihaz kontrol listesi işaretsiz. |
| 2026-12-20 | Görünüm `items-redesign.md` ile yenilendi (davranış/veri/filtre mantığı değişmedi; `items_screens_test` aynen geçti). |
| 2026-12-21 | İlan Ver/düzenle formu görseli yenilendi (`user-role.md` §5b); alanlar, doğrulama ve gönderim davranışı değişmedi, `item_form_test` aynen geçti. |
| 2026-12-21 | İlanlarım görseli yenilendi (özet şeridi, kota çubuğu, ret nedeni, boş durum eylemi; `user-role.md` §5c). Davranış/veri değişmedi, M-1…M-4 aynen geçti. |
| 2026-12-21 | İlan detayı görseli yenilendi (başlık kartı, bilgi/açıklama kartları; `user-role.md` §5d). Davranış değişmedi. |
| 2026-12-25 | **Tarih aralığı filtresi** (kullanıcı: "Do step 2, then stop: Tarih aralığı filtresi"). Eksik analizinde US-14'ün tarih kısmının kodlanmadığı görüldü. Komut: `modules/items.md` "Tarih aralığı filtresi" → sağlayıcı → filtre alt sayfası ve çip → testler → üst dokümanlar. |
| 2026-12-25 | **Kod ve test:** `ItemsProvider.dateFrom/dateTo`, filtre alt sayfasında aralık seçici ve "Tarih" çipi, `tr_TR` yerelleştirmesi (`main.dart`, `pubspec.yaml`). DF-T1…T4; tüm testler 634 geçti. Kural/dizin değişmedi; cihazda denenmedi. |
| 2026-12-25 | **Yenileme ve sayfalama** (kullanıcı: "Do step 4, then stop: Süresi dolan ilanı yenileme ve sayfalama"). Komut: `02` §5.1 geçiş tablosu → `modules/items.md` → kural → depo/sağlayıcı → ekran → test. Karar: yenileme yeniden onaya gider; sayfalama ekran düzeyinde (gerekçe modül dokümanında). |
| 2026-12-25 | **Kod ve test:** `ItemsProvider.renew`, `ownerRenewsItem` kuralı, detayda "Yeniden yayınla", `PagedListView` (İlanlar, İlanlarım). YS-1…YS-5; tüm testler 645 geçti. Kural yalnız derlendi; yayın ayrı onay bekliyor. |
| 2026-12-25 | **Yenileme kuralı yayınlandı:** kullanıcı onayıyla ("Kuralı yayınla"), `firebase deploy --only firestore:rules --project mobilders-app`; derleme hatasız. Canlıda yenileme henüz denenmedi. |

## Ek (Aşama 8): favoriler ve sunucu sayfalaması
Şartname: `docs/modules/items.md` "Favoriler" ve "Sayfalama". Dosyalar: `favorite_repository.dart`, `favorites_provider.dart`, `favorites_screen.dart`, `item_resolver.dart`; `ItemRepository.watchActive(type, limit)`, `countActive`, `fetchActive`, `watchItem`.
| 2026-12-31 | **İlan paylaşma (US-17)** kodlandı (`share_plus`); PY-T1…T2; cihazda denenmedi. |

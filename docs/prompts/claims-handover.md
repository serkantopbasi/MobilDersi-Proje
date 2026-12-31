# PROMPT 07 – Eşleşme, Sahiplik Talebi ve Teslim  ·  Sürüm 1

> Üretim sırası: bu prompt → `04` güncellemesi → `firestore.rules` + dizinler → model/repository/provider → ekranlar → testler → "Süreç kaydı".
> Modül özeti: `docs/modules/claims-handover.md`. Veri: `docs/04-database-design.md` §3.9–3.11. Önceki: `items.md`, `reference-data.md`.

## 1. Rol ve bağlam (yapay zekâya verilen talimat)
Sen kıdemli bir Flutter/Firebase geliştiricisisin. **Bulan Var** uygulamasında bulunan eşyanın sahibine **doğrulanarak** ulaştırıldığı süreci yazıyorsun. Katmanlar `models → repositories → providers → screens`; ekranlar Firestore'a doğrudan erişmez; durum yönetimi `provider`; metinler Türkçe; renkler tema şemasından (sabit renk yasak); yeni paket **eklenmez**. **Cloud Functions yoktur** (`02` §7): çok belgeli işlemler `WriteBatch` ile, eşleşme hesabı istemcide yapılır. Önce bu şartnameyi uygula, sonra kod, sonra test; bulduğun hataları süreç kaydına dürüstçe yaz. Doğrulanmayan hiçbir şeyi "yayında/denendi" diye yazma.

## 2. Amaç, kapsam, kapsam dışı
**Kapsam içi:** `matches`, `claims`, `handovers` + kurallar + dizinler · `items` kurallarına `active → matched → returned` ve `matched → active` geçişleri ve talebi olan kişinin ilanı okuması · S-13, S-14, S-15, S-16, S-22, S-23 · S-07'ye "Bu benim" · Moderasyon sekmesinin sekmelenmesi · ana sayfa kartları.
**Kapsam dışı:** mesajlaşma/sohbet düğmesi (yok) · bildirim yazımı · `audit_logs` · şikayet · fotoğraf · kayıp ilanın otomatik kapanması (A-2) · rakip taleplerin otomatik reddi.

## 3. Veri modelleri (`lib/models/claim_models.dart`)
`04` §3.9–3.11 şu eklerle **önce güncellenir**: `matches` + `lostOwnerId`, `foundOwnerId`; `handovers` + `participants` (list<str> `[finderId, ownerId]`), `directApproved` (bool, varsayılan `false`), `dropOffPointName` (denormalize), durum `planning` (`planning | scheduled | completed | cancelled`).
```
enum ClaimStatus { pending, approved, rejected, withdrawn }          // value = küçük harf; etiket: Beklemede/Onaylandı/Reddedildi/Geri çekildi
enum MatchStatus { suggested, confirmed, dismissed }                 // Önerildi/Onaylandı/Reddedildi
enum HandoverStatus { planning, scheduled, completed, cancelled }    // Planlanıyor/Planlandı/Tamamlandı/İptal edildi
enum HandoverMethod { dropOff('drop_off'), direct('direct') }        // Teslim noktasına bırakma / Doğrudan buluşma
```
Bilinmeyen durum değeri **güvenli varsayılana** düşer (claim→`rejected`, match→`dismissed`, handover→`cancelled`); bozuk/eksik alan çökmez (`items` ile aynı yaklaşım).
**`Claim`**: `id, itemId, itemTitle (denormalize), itemOwnerId, claimantId, claimantName, evidence, status, finderNote?, decisionNote?, decidedBy?, createdAt, updatedAt`. `ClaimDraft`: `itemId, evidence`.
**`ItemMatch`**: `id, lostItemId, foundItemId, lostOwnerId, foundOwnerId, lostTitle, foundTitle, score, reasons (list<str>), status, reviewedBy?, createdAt`. (`Match` adı `dart:core` ile çakışmaz ama `RegExpMatch` ile karışır; sınıf adı `ItemMatch`.)
**`Handover`**: `id (=claimId), claimId, itemId, itemTitle, finderId, ownerId, participants, method?, dropOffPointId?, dropOffPointName?, scheduledAt?, status, directApproved, finderConfirmed, ownerConfirmed, completedBy?, completedAt?, createdAt, updatedAt`; getter `isReadyToComplete` = `status == scheduled && finderConfirmed && ownerConfirmed && (method != direct || directApproved)`.
Kimlik üreticileri `core/claim_ids.dart`: `claimId(itemId, uid)`, `matchId(lostId, foundId)` — belge kimliği **bileşik anahtardır** (`04` §4).

## 4. Backend
### 4.1 Kurallar
Ortak: giriş yapmış, `notBlocked()`; rol yardımcıları mevcut `isModerator()` (admin dahil). `viewer` bu koleksiyonların **hiçbirini okuyamaz/yazamaz**.
| Koleksiyon / işlem | Kim | Koşul |
|---|---|---|
| `claims` read | talep eden, ilan sahibi (`itemOwnerId`), moderatör/admin | — |
| `claims` create | `user/moderator/admin`, engelsiz | kimlik `== itemId + '_' + uid`; `claimantId == uid`; `status == 'pending'`; ilan **var, `type == found`, `status == active`**; `itemOwnerId == item.createdBy`; `item.createdBy != uid`; `evidence` 10–500; `claimantName` 1–60; `createdAt == updatedAt == request.time`; yalnız izinli alanlar |
| `claims` update — geri çekme | talep eden | `pending → withdrawn`; yalnız `status, updatedAt` |
| `claims` update — bulan notu | `itemOwnerId` | eski durum `pending`; yalnız `finderNote` (1–300), `updatedAt` |
| `claims` update — karar | moderatör/admin | `pending → approved/rejected`; yalnız `status, decisionNote, decidedBy, updatedAt`; `decidedBy == uid`; ret/not 3–300 |
| `claims` delete | kimse | — |
| `matches` read | `lostOwnerId == uid`, moderatör/admin | — |
| `matches` create | moderatör/admin | kimlik biçimi; `lost` ilan `type == lost`, `found` ilan `type == found`; `score` 0–110; `status == 'suggested'`; sahip alanları ilanlarla tutarlı |
| `matches` update | moderatör/admin | `suggested → confirmed/dismissed`; yalnız `status, reviewedBy, updatedAt` |
| `handovers` read | `participants` içinde olan, moderatör/admin | — |
| `handovers` create | moderatör/admin | kimlik `== claimId`; talep `approved`; `status == 'planning'`; `finderId/ownerId` talep ve ilanla tutarlı; `participants == [finderId, ownerId]`; onaylar `false`, `directApproved == false` |
| `handovers` update — plan | katılımcı | `planning/scheduled` iken; yalnız `method, dropOffPointId, dropOffPointName, scheduledAt, status (→ scheduled), finderConfirmed, ownerConfirmed (ikisi false'a), updatedAt`; `drop_off` ise nokta **var ve aktif**; zaman gelecekte |
| `handovers` update — kendi onayı | katılımcı | `scheduled` iken; **yalnız kendi** bayrağı `false → true` (`finderId == uid` ise `finderConfirmed`, `ownerId == uid` ise `ownerConfirmed`), `updatedAt` |
| `handovers` update — doğrudan onay | moderatör/admin | `method == direct`; yalnız `directApproved, updatedAt` |
| `handovers` update — kapanış | moderatör/admin | `scheduled → completed`; iki onay `true`; `direct` ise `directApproved`; yalnız `status, completedBy, completedAt, updatedAt` |
| `handovers` update — iptal | moderatör/admin | `planning/scheduled → cancelled`; yalnız `status, updatedAt` |
**`items` kural eki (mevcut kuralları bozmadan):** (a) moderatör/admin `active → matched` ve `matched → returned/active`, yalnız `status, updatedAt`; `active → matched` için **aynı batch'te** ilgili talebin `approved` olması `getAfter()` ile doğrulanır; (b) **okuma:** ilan `matched/returned` iken o ilana ait talebi olan (`exists(claims/{itemId}_{uid})`) kullanıcı da okuyabilir; (c) sahibi `matched/returned` ilanı düzenleyemez/kapatamaz (mevcut kural zaten `pending/rejected`/`active` ile sınırlı; **test edilir**).
**Bilinen sınırlar (prompt'a yazılır, kural zorlayamaz):** eşleşme puanının doğruluğu; "tek aktif handover" yarışı (aynı ilana iki moderatör aynı anda onay verirse `getAfter`/durum koşulu ikincisini reddeder, ama ayrıntı **emülatörsüz denenmemiştir**); moderatör kendi talebini onaylayabilir (A-3).
### 4.2 Dizinler (`firestore.indexes.json` birleşik güncellenir; mevcut 2 `items` dizini **korunur**)
`claims`: `(itemOwnerId ASC, createdAt DESC)` gelen talepler · `(claimantId ASC, createdAt DESC)` taleplerim · `(status ASC, createdAt ASC)` moderatör kuyruğu. `matches`: `(lostOwnerId ASC, createdAt DESC)` · `(status ASC, score DESC)` moderatör kuyruğu. `handovers`: `(participants ARRAY_CONTAINS, createdAt DESC)` · `(status ASC, createdAt ASC)` moderatör kuyruğu. (`04` §5'teki tabloya göre güncellenir.)
### 4.3 Repository'ler (`lib/repositories/`)
`ClaimRepository`: `watchMine(uid)` · `watchIncoming(uid)` · `watchPendingAll()` (staff) · `create(ClaimDraft, claimant uid, name, Item)` (kimlik `claimId`; `Future<void>`; çakışma → `already-exists`/`permission-denied` → "Bu ilana zaten talepte bulundunuz.") · `withdraw(id)` · `setFinderNote(id, note)` · **`approve(claim, reviewerUid, note?)`**: **tek `WriteBatch`** — talep `approved` + ilan `matched` + `handovers/{id}` `planning` · `reject(id, reviewerUid, note)`.
`MatchRepository`: `watchForOwner(uid)` · `watchSuggested()` (staff) · `saveSuggestions(List<ItemMatch>)` (batch, `set` ile; **mevcut kimlik üzerine yazmaz**: önce var mı bakılmaz, kural `create`'e izin verir; çakışma sessizce atlanır) · `confirm(id, reviewer)` · `dismiss(id, reviewer)`.
`HandoverRepository`: `watchMine(uid)` · `watchScheduled()` (staff) · `savePlan(id, method, point?, scheduledAt)` (onayları sıfırlar, `scheduled`) · `confirmMine(id, isFinder)` · `approveDirect(id)` · **`complete(handover, reviewerUid)`**: batch — handover `completed` + ilan `returned` · **`cancel(handover, reviewerUid, note)`**: batch — handover `cancelled` + ilan `active` + talep `rejected`.
Hepsi soyut sınıf + `Firestore…` uygulaması; testlerde `Fake…` (kimlik/çakışma/batch davranışını taklit eder). `createdAt/updatedAt = FieldValue.serverTimestamp()`.

## 5. İstemci mantığı
- **`core/match_scoring.dart`** `int scoreMatch(Item lost, Item found)` ve `List<String> matchReasons(...)`: tür karşıt olmalı değilse `0`; **kategori aynı** 40 (aynı değilse **0 döner**, çünkü koşul zorunlu), **ilçe aynı** 30 (aynı değilse 0 döner), mahalle ikisinde de var ve aynı +10, tarih farkı `d` gün: `d > 14` → 0 döner (koşul); aksi halde `round(20 × (1 − d/14))`, ortak anahtar kelime sayısı `k` → `min(10, k × 2)`. Eşik `AppConstants.matchThreshold = 60`; azami 110. `reasons`: `category`, `district`, `neighborhood`, `date`, `keywords`.
- **`ClaimsProvider(claimRepo, matchRepo, handoverRepo, {now})`**: `start(uid, isStaff)`/`stop()`; `myClaims`, `incomingClaims`, `pendingClaims` (staff, en eski önce), `myMatches`, `suggestedMatches` (staff, puan azalan), `myHandovers`, `scheduledHandovers` (staff). `loading`, `error`, `busy`. İşlemler `Future<bool>` + `busy` guard + hata → `dataErrorMessage`:
  `createClaim(Item, evidence)` (kontroller: ilan `found+active`, sahibi değil, `viewer` değil, kanıt 10–500 + **hassas veri yok**, aynı ilana mevcut talep yok) · `withdraw` · `setFinderNote` · `approveClaim(claim, note?)` · `rejectClaim(claim, note)` (3–300) · `savePlan(handover, method, point?, when)` (`drop_off` ise nokta seçili ve aktif; zaman şimdiden ileri) · `confirmMine(handover)` · `approveDirect` · `completeHandover` (yalnız `isReadyToComplete`) · `cancelHandover(handover, note)` · `confirmMatch/dismissMatch`.
  **`suggestFor(Item approved, List<Item> pool)`**: onaylanan ilanın karşı türdeki **yayındaki** ilanlarla eşleşmelerini hesaplar, eşiği geçenleri `saveSuggestions` ile yazar; **hata fırlatmaz** (en iyi çaba; sonuç `bool`).
- **Entegrasyon:** `ItemsProvider.approve` başarılı olunca `ClaimsProvider.suggestFor` çağrılır (`ModerationScreen`/`ItemDetailScreen` içinden, **onay başarısız olursa çağrılmaz; eşleşme başarısız olursa onay geri alınmaz**).
- **`ClaimsScope`** (`lib/widgets/claims_scope.dart`): `ItemsScope` ile aynı kalıp; `viewer` için `start` çağırmaz. `AuthGate` → `ReferenceScope(child: ItemsScope(child: ClaimsScope(child: AppShell())))`.
- Doğrulayıcılar `core/claim_validators.dart`: `validateEvidence` (10–500 + hassas veri), `validateDecisionNote` (3–300), `validateFinderNote` (1–300), `validateHandoverTime(DateTime?, now)`.

## 6. Ekranlar
### 6.1 S-07 güncellemesi
`found + active` ve kullanıcı sahibi değil ve `viewer` değilse **"Bu benim"** (birincil buton) → S-14. Kullanıcının bu ilana talebi varsa buton yerine talep durum rozeti + S-15'e bağlantı. Sahibine: "Gelen talepler (n)" bağlantısı. Mevcut eylem matrisi bozulmaz (test güncellenir).
### 6.2 S-13 `MatchSuggestionsScreen`
Dashboard "Eşleşme önerilerim" kartı ve ilanlarımdan açılır. Kayıp ilanlarıma gelen `suggested/confirmed` eşleşmeler; kartta bulunan ilanın başlığı, ilçe, **puan çubuğu** (yalnız renk değil "%75 uyum" metni) ve nedenler çipleri; dokununca bulunan ilan detayı (**okuma kuralı**: ilan `active` olmalı; değilse "İlan artık yayında değil"). Dört durum. Kullanıcı eşleşmeyi kendi başına değiştiremez.
### 6.3 S-14 `ClaimFormScreen(item)`
Üstte ilan özeti; **Kanıt** alanı (çok satırlı, 10–500, sayaç), sabit uyarı: "Eşyanın yalnızca sahibinin bileceği bir özelliğini yazın. Kimlik, kart, IBAN veya telefon numarası yazmayın." Gönder → başarıda S-15 (Taleplerim) ve `SnackBar`. `busy` iken kilit; hata `ErrorBanner`.
### 6.4 S-15 `ClaimsScreen`
`TabBar` **Taleplerim | Gelen talepler** (dashboard kartı ve S-07 bağlantısıyla açılır; `viewer` erişemez). Kart: ilan başlığı, talep durumu rozeti (`ClaimStatusChip`), tarih. Taleplerimde `pending` → "Geri çek" (onay penceresi); `approved` → "Teslim planı" (S-16). Gelen taleplerde kanıt metni, "Not yaz" alt sayfası (`finderNote`), karar bekliyorsa "Moderatör kararı bekleniyor" notu; `approved` → "Teslim planı". Boş: "Henüz talep yok." Kanıt, **yalnız ilgili iki taraf ve moderatörde** görünür (kural).
### 6.5 S-16 `HandoverScreen(handoverId)`
Durum şeridi **Planlanıyor → Planlandı → Tamamlandı** (iptal ise ayrı rozet). Yöntem `SegmentedButton`: Teslim noktası / Doğrudan buluşma. Teslim noktası: aktif noktalar (ilçe filtreli, `ReferenceProvider`), seçili nokta adı+adres; Doğrudan: uyarı "Doğrudan buluşma moderatör onayı gerektirir." ve onay durumu. Zaman: `showDatePicker`+`showTimePicker` (geçmiş seçilemez). **Planı kaydet** → `scheduled` (onaylar sıfırlanır). Altında iki onay: "Eşyayı teslim ettim/aldım" anahtarı **yalnız kendi tarafı** için etkin, karşı tarafınki salt okunur gösterge. `completed` ise tüm alanlar salt okunur ve "Teslim tamamlandı".
### 6.6 S-22 `ClaimReviewScreen` (Moderasyon sekmesi → "Talepler" ve "Eşleşmeler")
Bekleyen talepler (en eski önce): ilan özeti, kanıt, bulanın notu; **Onayla** (isteğe bağlı not) / **Reddet** (gerekçe 3–300, alt sayfa). Onayda batch başarısız olursa "İlan başka bir talebe verilmiş olabilir; yenileyin." Eşleşmeler: puan azalan; **Onayla / Yoksay**. `RoleGuard(moderator, admin)`.
### 6.7 S-23 `HandoverReviewScreen` (Moderasyon sekmesi → "Teslimler")
`planning/scheduled` teslimler: yöntem, nokta, zaman, iki onay durumu. Doğrudan buluşma için **"Buluşmayı onayla"**; `isReadyToComplete` iken **"Teslimi tamamla"** (onay penceresi); her zaman **"İptal et"** (gerekçe zorunlu).
### 6.8 Gezinti ve ortak bileşenler
`moderation` sekmesi `ModerationHubScreen`: `TabBar` **İlanlar** (mevcut S-21) · **Talepler** · **Eşleşmeler** · **Teslimler**; sekme etiketlerinde bekleyen sayı. Ana sayfa: `user/moderator/admin` "Taleplerim" kartı **"yakında" olmaktan çıkar** (S-15), "Eşleşme önerilerim" kartı (S-13); moderatöre/yöneticiye "Bekleyen talepler". Yeni bileşenler: `ClaimStatusChip`, `HandoverStatusChip`, `MatchScoreBar`. Mevcut `ItemCard` ve `StatusChip` korunur.

## 7. Güvenlik ve tehdit modeli
Başkası adına talep (kural: kimlik ve `claimantId == uid`) · kendi ilanına talep (kural) · `viewer` talep açması (kural: rol) · aynı ilana tekrar talep (kimlik + kural) · talep sahibinin kararı kendi vermesi (kural: yalnız moderatör `approved/rejected`) · bulanın karar vermesi (kural: yalnız `finderNote`) · karşı tarafın onayını işaretleme (kural: yalnız kendi bayrağı) · kanıtı üçüncü kişinin okuması (kural: read) · pasif/yanlış teslim noktası (kural: nokta aktif) · yarım kayıt (batch) · hassas veri (**yalnız istemci**) · sahte eşleşme yazma (kural: yalnız staff) · doğrudan buluşmanın moderatörsüz ilerlemesi (kural: `directApproved` olmadan kapanış yok).

## 8. Erişilebilirlik ve kenar durumlar
Rozetler ikon+metin; puan çubuğu metinli; dokunma hedefi ≥ 48 dp; %200 yazıda taşma yok (alt sayfalar kaydırılabilir); iki onay anahtarı `Semantics` etiketli ("Karşı taraf onayladı/onaylamadı"). İlan/talep/nokta silinmiş veya pasifse **denormalize** ad gösterilir. Çevrimdışı → yazma açık hata verir. Teslim iptalinde ilan `active`'e döner ve süresi bitmişse `Süresi doldu` olarak görünür (mevcut `isExpired`).

## 9. Test planı (Firebase'siz; `Fake…Repository`)
**Birim:** `claim_models_test` (gidiş-dönüş, bilinmeyen durum güvenli varsayılan, bozuk veri çökmez, `isReadyToComplete` tüm kombinasyonlar) · `match_scoring_test` (puan **tam 59/60 sınırı**, ilçe/kategori farklı → 0, tarih 14/15 gün, mahalle +10, kelime tavanı 10, tür aynı → 0, azami 110) · `claim_ids_test` · `claim_validators_test` (kanıt 9/10/500/501, hassas veri, not sınırları, geçmiş zaman).
**Provider (`claims_provider_test`):** `createClaim` (kendi ilanı, non-found, non-active, viewer, ikinci talep, hassas veri, başarı), `busy` guard, `permission-denied`→yetki mesajı, `approveClaim` batch argümanları, `rejectClaim` kısa gerekçe, `savePlan` (`drop_off` noktasız/pasif nokta/geçmiş zaman reddi), `confirmMine` yalnız kendi tarafı, `completeHandover` hazır değilken reddi, `cancelHandover` gerekçesiz reddi, staff listeleri yalnız staff'a (sıralama), `suggestFor` eşiği, **hata fırlatmama**, `stop` temizler, **onay hatasında eşleşme çağrılmaz**.
**Widget:** `claim_form_test` (boş/kısa/uzun kanıt, hassas veri hatası, gönderim doğru `ClaimDraft`, busy kilidi) · `claims_screen_test` (iki sekme, dört durum, geri çek onay penceresi, not alt sayfası, "Teslim planı" yalnız `approved`) · `handover_screen_test` (durum şeridi, yöntem değişince alanlar, doğrudan uyarısı, geçmiş zaman seçilemez, yalnız kendi onay anahtarı etkin, `completed` salt okunur) · `match_suggestions_test` · `claim_review_test` (en eski önce, onay/ret, batch hatası mesajı, `RoleGuard`) · `handover_review_test` (tamamla yalnız hazırken, iptal gerekçe zorunlu, doğrudan onay) · `moderation_hub_test` (4 sekme, sayılar) · `item_detail_test` güncellemesi ("Bu benim" matrisi: sahibi/viewer/başkası/mevcut talep) · dashboard kart testleri. 
**Kural (elle, Rules Playground; otomatik değil):** [ ] talep: sahibi olmayan user oluşturur, sahibi/viewer/engelli reddedilir, `active` olmayan ilana reddedilir · [ ] üçüncü kişi talebi okuyamaz · [ ] bulan yalnız `finderNote` yazar · [ ] karar yalnız moderatör · [ ] onay batch'i (talep+ilan+handover) tek seferde geçer; tek başına `items → matched` reddedilir · [ ] katılımcı karşı tarafın bayrağını yazamaz · [ ] doğrudan buluşma `directApproved` olmadan kapanamaz · [ ] mevcut `items` kuralları bozulmadı (regresyon).
**Cihazda elle (işaretsiz kalır):** [ ] kurallar ve dizinler yayında (canlı kural geri okundu) · [ ] bulunan ilan → başka kullanıcı "Bu benim" → moderatör onaylar → ilan `matched` → teslim planı → iki onay → moderatör tamamlar → ilan `returned` · [ ] ret + gerekçe görünür · [ ] iptal → ilan tekrar yayında · [ ] kayıp ilan onayı → eşleşme önerisi S-13'te görünür · [ ] viewer'da hiçbiri görünmez · [ ] koyu tema, %200 yazı.

## 10. Kabul kriterleri
`firebase_validate_security_rules` geçerli; tüm otomatik testler geçiyor (önceki 242 dahil); `flutter analyze` temiz; ekranlar dört durumu gösteriyor; **kurallar ve dizinler yayınlanıp canlı kural geri okunmadan "yayında" yazılmaz**; `docs/04`, `docs/01`, `docs/02` §8, `docs/05` ve modül dokümanı kodla **tutarlı** güncellenir; `docs/modules/claims-handover.md` "Durum" satırı gerçeği yansıtır.

## 11. Diğer modüllerle ilişki
`items`: durum geçişleri, `ModerationScreen` kalıbı. `reference-data`: `drop_off_points`. `messaging-notifications` (sonra): talebe bağlı sohbet (`claimId` = konuşma kimliği önerisi), karar/teslim bildirimleri. `moderation` (sonra): `audit_logs`, şikayet. `reports-statistics`: çözülme oranı.

## Süreç kaydı (PDD izlenebilirliği)
| Tarih | Olay |
|---|---|
| 2026-12-19 | Prompt v1 ve modül dokümanı yazıldı (kullanıcı onayladığı sırayla: önce `items` kuralları yayınlandı, sonra bu modül). **Kod, kural, dizin ve test henüz yok.** |
| 2026-12-19 | Tasarım kararları (kullanıcıya açık, itiraz edilebilir): (1) moderatör onayında **tek batch** (talep + ilan `matched` + `handover planning`); (2) `handovers`'a `participants`, `directApproved`, `dropOffPointName` ve `planning` durumu eklendi (`04` §3.11 bu modülün ilk adımında güncellenir); (3) `matches`'e `lostOwnerId`, `foundOwnerId` eklendi; (4) eşleşme yalnız ilan **onay anında** ve en iyi çabayla yazılır; (5) bu modülde mesajlaşma/bildirim **yok**; (6) rakip talepler elle kapatılır. Açık maddeler: modül dokümanı A-2, A-3. |
| 2026-12-19 | `04` (§3.9–3.11, §5, §7), `01` (durum) ve `02` §8 bu modülün alanlarıyla **kodtan önce** güncellendi; böylece doküman–kod tutarlılığı şartı baştan sağlandı. |
| 2026-12-19 | **Kodlandı.** Kurallar (`claims`, `matches`, `handovers` + `items` geçişleri) ve 7 dizin yazıldı; `firebase deploy --only firestore --dry-run` ile **derlendi**, **yayınlanmadı**. Kod: `claim_models`, `claim_ids`, `claim_validators`, `match_scoring`, 3 repository, `ClaimsProvider`, `ClaimsScope`, `claim_widgets`, `ClaimFormScreen`, `ClaimsScreen`, `HandoverScreen`, `MatchSuggestionsScreen`, `claim_review_tabs`; `ModerationScreen` 4 sekmeli merkeze, `ItemDetailScreen` "Bu benim" ve onay→eşleşme, `DashboardScreen` yeni kartlar, `main.dart` sağlayıcı ve kapsam bağlandı. |
| 2026-12-19 | **Sapma 1 (kural tasarımı):** `items` belgesine **`matchedClaimId`** alanı eklendi (prompt'ta yoktu). Neden: `matched → returned/active` kuralı ilgili teslimi `getAfter` ile doğrulamak için talep kimliğine ihtiyaç duyar ve ilan belgesinden bu kimliği türetmenin başka yolu yok. `04` §3.7 ve `Item` modeli güncellendi. |
| 2026-12-19 | **Sapma 2 (kapsam daraltma):** §4.1 `items` kural eki (b) — talebi olan kullanıcının `matched/returned` ilanı okuması — **eklenmedi**. Neden: hiçbir ekran buna ihtiyaç duymuyor (ekranlar denormalize `itemTitle` kullanır); gereksiz okuma yüzeyi açmamak için. |
| 2026-12-19 | **Sapma 3:** `saveSuggestions` prompt'ta batch idi; kuralda mevcut kimliğe yazma reddedildiği ve **batch tek hatada tümüyle başarısız olduğu** için öneriler **tek tek** yazılıp kural reddi sessizce atlanıyor. `MatchRepository.saveSuggestions` yazılan sayıyı döner. |
| 2026-12-19 | **Sapma 4:** S-22/S-23 ayrı ekran yerine Moderasyon merkezinin **sekme gövdeleri** (`ClaimReviewTab`, `MatchReviewTab`, `HandoverReviewTab`); `ClaimReviewScreen`/`HandoverReviewScreen` adları kullanılmadı. Moderatör/yönetici ana sayfasına da "Taleplerim" ve (kullanıcı için) "Eşleşme önerilerim" kartı eklendi; eski "yakında" bildirimi hiçbir kart tarafından kullanılmadığı için kodda kaldı ama **test edilmiyor**. |
| 2026-12-19 | **Testin bulduğu gerçek hata:** `Claim.fromMap` gibi modeller `m['status'] as String?` dönüşümü yaptığı için alan **yanlış tipte** gelirse (ör. sayı) `TypeError` ile **çöküyordu**; "bozuk veri çökmez" ilkesi (`items` dahil) bu noktada **yanlıştı**. `fromString` parametresi `Object?` yapıldı; `Item`, `DropOffPoint`, `AppUser` dahil tüm `fromString` çağrıları düzeltildi. |
| 2026-12-19 | Test hatası (kod değil): ilan onayı sonrası "İlan onaylandı." SnackBar'ı `pumpAndSettle` içinde süresi dolup kayboluyordu; kontrol çıkarıldı. Mevcut testler: `dashboard_screen_test` (yeni kartlar, 3000 px yükseklik) ve `drop_off_points_screen_test` D-9 (uzayan liste için büyük ekran) güncellendi. |
| 2026-12-19 | Test: **360 test geçti** (önceki 242 + 118 yeni), `flutter analyze` temiz. **Kurallar emülatörle test EDİLMEDİ, yayınlanmadı; cihazda ve gerçek Firestore'da denenmedi.** §9 kural ve cihaz kontrol listeleri işaretsiz. |
| 2026-12-21 | **Yayınlandı:** `firebase deploy --only firestore --project mobilders-app` başarılı ("released rules", dizinler de). **Dosya bütün olarak yayınlandığından önceden yayınlanmamış `claims-handover` kuralları da canlıya çıktı.** Canlı kural geri okunmadı (kullanılabilir MCP aracı başka projeye bağlıydı); kurallar emülatör/Playground'da denenmedi, gerçek cihazda akış denenmedi. |
| 2026-12-21 | Talepler, talep formu ve eşleşme önerileri görseli yenilendi (`user-role.md` §5e); davranış değişmedi, teslim planı ekranına dokunulmadı. |
| 2026-12-31 | **Teslim kodu (US-28)** kodlandı; TK-1…TK-3 ve kural testi geçti; kural yayını bekliyor. |
| 2026-12-31 | **Kural yayınlandı:** kullanıcı onayıyla ("Yayınla ve kur"), `mobilders-app`; derleme hatasız. Uygulama iPhone 13'e kuruldu; akış henüz denenmedi. |

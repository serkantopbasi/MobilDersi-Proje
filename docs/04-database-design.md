# 04 – Veri Tabanı Tasarımı (Cloud Firestore)

> Durum: **Taslak v2 (2026-12-17)** – kararlar işlendi (fotoğraf, sesli mesaj, Malatya). Kaynak gereksinim: `02-functional-requirements.md`. Yetki: `02` §4 ve `06`.
> **Hedef: en az 15 koleksiyon.** Bu tasarım **18** koleksiyon içerir (fotoğraf onaylandı, `item_photos` dahil).
> Gerçekte kodlanmış olan: yalnızca `users` (aşağıda "Uygulama durumu").

## 1. Genel ilkeler
- **Kimlikler:** `users` belge kimliği = Firebase `uid`. `role_permissions` kimliği = rol adı. `app_settings` tek belge `global`. Diğerleri otomatik kimlik.
- **Alan adları** `camelCase`, koleksiyon adları `snake_case` ve İngilizce; kullanıcıya görünen metinler Türkçe.
- **Zaman damgaları:** `createdAt`, `updatedAt` her zaman `FieldValue.serverTimestamp()` (istemci saati kullanılmaz).
- **Yumuşak silme:** İlan, talep, şikayet gibi iş kayıtları **silinmez**, `status` ile kapatılır (denetim izi). Gerçek silme yalnızca yönetici ve yalnızca tanım verilerinde.
- **Kayıt sahibi:** Her iş kaydında `createdBy` (uid) bulunur; kurallar `createdBy == request.auth.uid` zorunlu kılar.
- **Türetilmiş (denormalize) alanlar:** Liste performansı için `items`'ta `categoryName`, `districtName` tutulur; kaynak tanım değişirse yöneticice toplu güncellenir (nadir). Kimlik alanları (`categoryId`, `districtId`) **asıl** alandır.
- **Enum değerleri** İngilizce küçük harf string (`'active'`), arayüzde Türkçe karşılığı gösterilir.
- **Sayfalama:** Listeler `orderBy(createdAt desc).limit(20)` + `startAfterDocument`. *Uygulama durumu (2026-12-25, Aşama 8): yayındaki ilanlar tür başına `limit` sorgusuyla (20'şer artar) ve `count()` sayımıyla okunur; arama/filtre/yakınlıkta tümü yüklenir (`docs/modules/items.md` "Sayfalama").*

## 2. Varlık-ilişki özeti
```
users ──< items >── categories
  │         │ └──── districts ──< neighborhoods
  │         ├──< item_photos
  │         ├──< matches >── items (karşı tür)
  │         ├──< claims ──── users (talep eden)
  │         │      └──< handovers >── drop_off_points
  │         └──< reports
  ├──< favorites >── items
  ├──< conversations ──< messages        (conversation ⇄ claim)
  ├──< notifications
  └──< audit_logs
role_permissions · app_settings           (bağımsız yapılandırma)
```
**İlişki özeti:** bir `user` çok `item` açar (1–N) · bir `item` çok `claim` alır (1–N) · bir `claim` en çok bir `handover` üretir (1–1) · `match`, iki `item`'ı bağlar (N–N, ayrı kayıtla) · `conversation`, bir `claim`'e bağlıdır (1–1) ve iki katılımcısı vardır.

## 3. Koleksiyonlar
`*` = zorunlu. Tip kısaltmaları: `str` string, `int` sayı, `bool`, `ts` timestamp, `ref` başka belgenin kimliği (string), `list<>` dizi.

### 3.1 `users` *(kodlandı)*
| Alan | Tip | Açıklama |
|---|---|---|
| `email`* | str | küçük harf, sonradan değişmez (kural: `== request.auth.token.email`) |
| `displayName`* | str | 2–60 karakter |
| `role`* | str | `admin` \| `moderator` \| `user` \| `viewer` |
| `createdAt`* | ts | sunucu zamanı |
| `phone` | str | isteğe bağlı, yalnız `phoneVisible` ise onaylı süreçte paylaşılır |
| `phoneVisible` | bool | varsayılan `false` |
| `districtId` | ref → `districts` | ev ilçesi (öneri/filtre varsayılanı) |
| `isBlocked` | bool | varsayılan `false`; yalnız yönetici değiştirir |
| `updatedAt` | ts | |

### 3.2 `role_permissions` *(merkezi rol-yetki yapılandırması)*
Belge kimliği: `admin` / `moderator` / `user` / `viewer`.
Uygulama durumu: yalnız `screens`, `updatedBy`, `updatedAt` yazılır (`docs/modules/admin.md` §6).
| Alan | Tip | Açıklama |
|---|---|---|
| `label`* | str | Türkçe rol adı |
| `description` | str | |
| `permissions`* | map<str, list<str>> | kaynak → izinli işlemler, ör. `{ "items": ["create","read","update"] }` |
| `screens`* | list<str> | rolün görebileceği ekran/menü kimlikleri (bkz. `05`) |
| `updatedBy`, `updatedAt` | ref, ts | |

> Hocanın "rol ve yetki yönetimi merkezi bir yapı üzerinden" şartı: **arayüzdeki menü/ekran görünürlüğü** bu belgeden okunur. **Gerçek yetki** yine `firestore.rules`'tadır (kurallar bu belgeyi okumaz; ikisi `06`'daki tabloyla senkron tutulur).

### 3.3 `categories`
| Alan | Tip | Açıklama |
|---|---|---|
| `name`* | str | ör. Cüzdan, Telefon, Anahtar, Çanta, Evrak, Elektronik, Giyim, Evcil hayvan, Diğer |
| `icon`* | str | Material ikon adı |
| `order`* | int | sıralama |
| `isActive`* | bool | pasifse yeni ilanda seçilemez |

### 3.4 `districts`
| Alan | Tip | Açıklama |
|---|---|---|
| `name`* | str | ilçe adı |
| `isActive`* | bool | |

### 3.5 `neighborhoods`
| Alan | Tip | Açıklama |
|---|---|---|
| `name`* | str | |
| `districtId`* | ref → `districts` | **bütünlük:** var olan ilçe olmalı |
| `isActive`* | bool | |

### 3.6 `drop_off_points` *(emanet/teslim noktaları)*
| Alan | Tip | Açıklama |
|---|---|---|
| `name`* | str | ör. "Belediye Kayıp Eşya Birimi" |
| `type`* | str | `municipality` \| `police` \| `transport` \| `other` |
| `districtId`* | ref | |
| `address`* | str | |
| `workingHours` | str | serbest metin |
| `phone` | str | kurum telefonu |
| `isActive`* | bool | |

### 3.7 `items` *(ilanlar – ana koleksiyon)*
| Alan | Tip | Açıklama |
|---|---|---|
| `type`* | str | `lost` \| `found` |
| `status`* | str | `pending`, `active`, `matched`, `returned`, `closed`, `rejected`, `removed`, `expired`, `under_review` (bkz. `02` §5.1) |
| `title`* | str | 3–80 |
| `description`* | str | 10–1000 |
| `categoryId`* / `categoryName`* | ref / str | |
| `districtId`* / `districtName`* | ref / str | |
| `neighborhoodId` | ref | isteğe bağlı |
| `eventDate`* | ts | kaybolma/bulunma tarihi (gelecek olamaz) |
| `currentLocationNote` | str | yalnız `found`: eşya şu an nerede (ör. "bende", "X noktasına bırakıldı") |
| `keywords`* | list<str> | başlık+açıklamadan türetilen küçük harf kelimeler (arama/eşleşme) |
| `photoCount`* | int | 0–3 |
| `reportCount`* | int | şikayet sayacı (varsayılan 0) |
| `rejectionReason` | str | ret veya moderatörün kaldırma gerekçesi (3–300); ret sonrası sahibi düzenleyip gönderince silinir |
| `reviewedBy` | ref → `users` | onaylayan/reddeden moderatör |
| `location` | geopoint | **isteğe bağlı**, olayın yaklaşık yeri (≈110 m'ye yuvarlanmış); `location` modülüyle eklendi; ilan yayından kalkınca silinir (`modules/privacy.md`) |
| `matchedClaimId` | str | `matched/returned` iken onaylı talebin kimliği (= `handovers` kimliği); kurallar `getAfter` ile bununla doğrular (`claims-handover` ile eklendi) |
| `expiresAt`* | ts | `app_settings.itemValidityDays` ile |
| `createdBy`* | ref → `users` | |
| `createdAt`*, `updatedAt`* | ts | |

### 3.8 `item_photos` *(K-1 onaylandı)*
| Alan | Tip | Açıklama |
|---|---|---|
| `itemId`* | ref → `items` | |
| `inlineData`* | str | **Uygulanan yöntem (D-4, 2026-12-21):** sıkıştırılmış JPEG base64 (≤ 300 KB bayt → ≤ 410 000 karakter). Storage açılırsa `storagePath` eklenir |
| `sizeBytes`* | int | 1–307 200 |
| `order`* | int | 0–2; **belge kimliği `itemId_order`** (ilan başına ≤ 3) |
| `createdBy`*, `createdAt`* | ref, ts | |

### 3.9 `matches` *(eşleşme önerileri)*
| Alan | Tip | Açıklama |
|---|---|---|
| `lostItemId`* | ref → `items` | `type == lost` olmalı |
| `foundItemId`* | ref → `items` | `type == found` olmalı |
| `score`* | int | 0–110 (bkz. `02` §5.4) |
| `reasons`* | list<str> | ör. `["category","district","date"]` |
| `status`* | str | `suggested` \| `confirmed` \| `dismissed` |
| `lostOwnerId`*, `foundOwnerId`* | ref | ilan sahipleri (kural ve sorgu kolaylığı; `claims-handover` ile eklendi) |
| `lostTitle`, `foundTitle` | str | denormalize ilan başlıkları |
| `reviewedBy` | ref | moderatör |
| `createdAt`*, `updatedAt` | ts | |
Bütünlük: aynı (`lostItemId`,`foundItemId`) çifti **bir kez** (belge kimliği `"{lostItemId}_{foundItemId}"` yapılarak garanti edilir).

### 3.10 `claims` *(sahiplik talepleri)*
| Alan | Tip | Açıklama |
|---|---|---|
| `itemId`* | ref → `items` | `type == found` olmalı |
| `itemOwnerId`* | ref | ilan sahibi (bulan), sorguda kolaylık |
| `itemTitle`* | str | denormalize ilan başlığı |
| `claimantId`* | ref | talep eden (= `createdBy`) |
| `claimantName`* | str | denormalize talep eden adı (1–60) |
| `evidence`* | str | 10–500, ayırt edici özellik |
| `status`* | str | `pending` \| `approved` \| `rejected` \| `withdrawn` |
| `finderNote` | str | bulanın incelemesi |
| `decisionNote` | str | moderatör gerekçesi |
| `decidedBy` | ref | moderatör |
| `createdAt`*, `updatedAt`* | ts | |
Bütünlük: belge kimliği `"{itemId}_{claimantId}"` → bir kullanıcı bir ilana **tek talep** açar.

### 3.11 `handovers` *(teslim kayıtları)*
| Alan | Tip | Açıklama |
|---|---|---|
| `claimId`* | ref → `claims` | kimlik = `claimId` (1–1) |
| `itemId`* | ref | |
| `finderId`*, `ownerId`* | ref | |
| `participants`* | list<ref> | `[finderId, ownerId]`; `array-contains` sorgusu için |
| `itemTitle`* | str | denormalize |
| `method` | str | `drop_off` \| `direct`; plan yapılana kadar boş |
| `dropOffPointId` | ref → `drop_off_points` | `method == drop_off` ise zorunlu |
| `dropOffPointName` | str | denormalize (nokta pasifleşse de görünür) |
| `directApproved`* | bool | `direct` için moderatör onayı; varsayılan `false` |
| `scheduledAt` | ts | planlanan zaman |
| `status`* | str | `planning` \| `scheduled` \| `completed` \| `cancelled` (`planning`: talep onaylandı, plan henüz yok) |
| `finderConfirmed`*, `ownerConfirmed`* | bool | varsayılan `false` |
| `completedBy` | ref | moderatör |
| `completedAt` | ts | |
| `createdAt`*, `updatedAt`* | ts | |

### 3.12 `conversations`
Belge kimliği = `claimId` (talep başına bir konuşma).
| Alan | Tip | Açıklama |
|---|---|---|
| `claimId`*, `itemId`* | ref | |
| `participantIds`* | list<ref> (2) | yalnız bu iki kullanıcı okuyabilir |
| `lastMessage`, `lastMessageAt` | str, ts | liste önizlemesi (sesli mesajda "🎤 Sesli mesaj") |
| `unreadCount` | map<uid,int> | kullanıcı başına okunmamış sayısı (karşı taraf artırır, sahibi sıfırlar) |
| `isArchived`* | bool | teslim tamamlanınca `true` (salt okunur) |
| `reported` | bool | açık sohbet şikayeti var; `true` iken moderatör okuyabilir |
| `createdAt`* | ts | |

### 3.13 `messages` *(alt koleksiyon: `conversations/{id}/messages`)*
| Alan | Tip | Açıklama |
|---|---|---|
| `senderId`* | ref | `== request.auth.uid` |
| `type`* | str | `text` \| `voice` |
| `text` | str | `type == text` ise zorunlu, 1–1000 |
| `voicePath` / `inlineAudio` | str | `type == voice`: Storage yolu **veya** yedek base64 (≤ ~400 KB); tam biri dolu |
| `durationSec` | int | ses ise 1–60 |
| `readBy` | list<ref> | okuyan kullanıcılar (gönderen dahil değil); yalnız karşı taraf kendi uid'ini ekleyebilir (`arrayUnion`) |
| `createdAt`* | ts | |
İçerik değiştirilemez/silinemez; **tek izinli güncelleme** `readBy`'a kendi uid'ini eklemektir (okundu bilgisi).

*Uygulama notu (2026-12-23, M-1):* `conversations` alanları `itemTitle`, `lastSenderId`, `readAt{uid:ts}` ile genişledi; `isArchived` ve `messages.readBy` kullanılmıyor; `type` `text` veya (M-3) `voice`; ses `inlineAudio` base64 (≤ 450 000 karakter), `voicePath` kullanılmıyor. Ayrıntı: `modules/messaging-notifications.md` §2–3.

### 3.14 `notifications`
*Uygulama notu (2026-12-23, M-2):* bu koleksiyon **kullanılmıyor**; bildirimler istemcide mevcut kayıtlardan üretilir, yalnız okunan kimlikler `notification_state/{uid}` içinde tutulur (`modules/messaging-notifications.md` §7).

| Alan | Tip | Açıklama |
|---|---|---|
| `userId`* | ref | alıcı |
| `type`* | str | `item_approved`, `item_rejected`, `match_suggested`, `claim_received`, `claim_decided`, `handover_scheduled`, `handover_completed`, `message`, `report_result`, `account` |
| `title`*, `body`* | str | |
| `refCollection`, `refId` | str, ref | ilgili kayda gitmek için |
| `isRead`* | bool | varsayılan `false` |
| `createdAt`* | ts | |

### 3.15 `favorites`
Belge kimliği `"{userId}_{itemId}"`.
| Alan | Tip | Açıklama |
|---|---|---|
| `userId`*, `itemId`* | ref | |
| `createdAt`* | ts | |
Okuma/ekleme/silme yalnız sahibi; yalnız yayındaki ilan eklenir (`modules/items.md` "Favoriler").

### 3.16 `reports` *(şikayetler)*
| Alan | Tip | Açıklama |
|---|---|---|
| `itemId`* | ref | |
| `itemTitle`* | str | kuyrukta göstermek için kopya (kuralda ilanla eşitlenir) |
| `reason`* | str | `spam` \| `fake` \| `inappropriate` \| `personal_data` \| `other` |
| `details` | str | ≤ 300 |
| `status`* | str | `open` \| `upheld` \| `dismissed` |
| `reviewedBy`, `updatedAt` | ref, ts | karar verilince |
| `createdBy`*, `createdAt`* | ref, ts | |
Bütünlük: belge kimliği `"{itemId}_{createdBy}"` → bir kullanıcı bir ilanı **bir kez** şikayet eder (sayaç şişirilemez).

### 3.16a `chat_reports` *(sohbet şikayetleri)*
| Alan | Tip | Açıklama |
|---|---|---|
| `claimId`* | ref | konuşma |
| `itemTitle`* | str | kuyrukta göstermek için kopya (konuşmayla eşit) |
| `reason`* | str | `harassment` \| `fraud` \| `personal_data` \| `other` |
| `details` | str | ≤ 300 |
| `status`* | str | `open` \| `closed` |
| `reviewedBy`, `updatedAt` | ref, ts | sonuçlandırılınca |
| `createdBy`*, `createdAt`* | ref, ts | |
Belge kimliği `"{claimId}_{createdBy}"`. Karar notu `audit_logs.after.note` içindedir.

### 3.17 `audit_logs` *(işlem günlüğü – değiştirilemez)*
Uygulama durumu: yönetim ve moderatör işlemleri yazılır; eylem listesi `docs/modules/admin.md` §7. Moderatör işlemlerinde `after` alanı `title` ve gerekçe (`note`) taşır.
| Alan | Tip | Açıklama |
|---|---|---|
| `actorId`*, `actorRole`* | ref, str | |
| `action`* | str | `item.approve`, `item.reject`, `item.remove`, `claim.approve`, `handover.complete`, `user.role_change`, `user.block`, `settings.update` … |
| `targetCollection`*, `targetId`* | str, ref | |
| `before`, `after` | map | değişen alanların özeti (parola/e-posta içermez) |
| `createdAt`* | ts | |

### 3.18 `app_settings` *(tek belge: `global`)*
Uygulama durumu: ilk dört alan ve `updatedBy`, `updatedAt` kullanılır; `maintenanceMode` kodlanmadı (`docs/modules/admin.md` §5).
| Alan | Tip | Varsayılan |
|---|---|---|
| `itemValidityDays` | int | 60 |
| `maxPendingItemsPerUser` | int | 5 |
| `matchMinScore` | int | 60 |
| `reportThreshold` | int | 3 |
| `maintenanceMode` | bool | false |

### 3.19 `live_locations` *(alt koleksiyon: `handovers/{id}/live_locations/{uid}` – `location` modülü)*
| Alan | Tip | Açıklama |
|---|---|---|
| `uid`* | ref | belge kimliğiyle aynı; paylaşan kullanıcı |
| `location`* | geopoint | **tam hassasiyet**; yalnız teslimin iki tarafı okur |
| `accuracy`* | number | metre (0–10000) |
| `startedAt`*, `expiresAt`*, `updatedAt`* | ts | `expiresAt − startedAt ≤ 60 dk`; süre dolunca yazma kapanır |
Bütünlük: yalnız teslim `scheduled` iken yazılır; moderatör okuyamaz; sahibi silerek paylaşımı durdurur. Karşı taraf yalnız süresi dolmamış ve teslimi `scheduled` paylaşımı okur; süresi dolan artığı silebilir; moderatör teslim kapanışında siler. Kurallar: `docs/prompts/location.md` §6.2.

### 3.20 `contacts` *(alt koleksiyon: `handovers/{id}/contacts/{uid}` – `profile-settings` P-2)*
| Alan | Tip | Açıklama |
|---|---|---|
| `phone`* | str | paylaşanın profildeki numarasıyla aynı (kural) |
| `updatedAt`* | ts | |
Belge kimliği = paylaşan kullanıcı. Yazma/okuma koşulları: `docs/modules/profile-settings.md` §4.

## 4. Veri bütünlüğü ve tutarlılık
| Kural | Nasıl sağlanır |
|---|---|
| Sahte sahip (başkası adına kayıt) | Kurallar: `createdBy == request.auth.uid` |
| Rol yükseltme | Kurallar: `users.role` yalnızca `admin` |
| Yinelenen talep / şikayet / favori / eşleşme | **Belge kimliği bileşik anahtar** (yukarıdaki kimlikler); kurallar `create`'te kimliğin biçimini doğrular |
| Geçerli referans (ilçe, kategori, ilan) | Kurallar `exists()` ile ilişkili belgeyi doğrular (maliyet: okuma sayısı; yalnız yazmada) |
| Geçersiz durum geçişi | Kurallar eski→yeni `status` çiftini izinli tabloyla karşılaştırır (`02` §5.1) |
| Sayaçlar (`reportCount`) tutarlı | Şikayet oluşturma + sayaç artırma **tek `WriteBatch`/transaction**'da |
| Talep onayı → ilan durumu | Talep kararı + ilan `matched` + bildirim **tek batch** |
| Yarım kayıt | Çok belgeli işlemler batch/transaction; hata olursa hiçbiri yazılmaz |
| Silme | İş kayıtları silinmez (`status`); ilan sahibi yalnız `pending/rejected` ilanı silebilir |
| Değişmez kayıtlar | `audit_logs`, `messages`: kurallarda `update/delete` yok |

## 5. Dizinler (composite index)
| Koleksiyon | Alanlar | Kullanım |
|---|---|---|
| `items` | `status` ↑, `type` ↑, `createdAt` ↓ | yayındaki ilan listesi (sekme) |
| `items` | `status` ↑, `districtId` ↑, `createdAt` ↓ | ilçe filtresi |
| `items` | `status` ↑, `categoryId` ↑, `createdAt` ↓ | kategori filtresi |
| `items` | `createdBy` ↑, `createdAt` ↓ | ilanlarım |
| `items` | `status` ↑, `createdAt` ↑ | moderatör kuyruğu (en eski önce) |
| `claims` | `itemOwnerId` ↑, `status` ↑, `createdAt` ↓ | gelen talepler |
| `claims` | `claimantId` ↑, `createdAt` ↓ | taleplerim |
| `claims` | `status` ↑, `createdAt` ↑ | moderatör talep kuyruğu |
| `matches` | `lostOwnerId` ↑, `createdAt` ↓ | eşleşme önerilerim |
| `handovers` | `participants` (array-contains), `createdAt` ↓ | teslimlerim |
| `handovers` | `status` ↑, `createdAt` ↑ | moderatör teslim kuyruğu |
| `notifications` | `userId` ↑, `createdAt` ↓ | bildirim listesi |
| `notifications` | `userId` ↑, `isRead` ↑ | okunmamış sayısı |
| `matches` | `status` ↑, `score` ↓ | moderatör eşleşme kuyruğu |
| `reports` | `status` ↑, `createdAt` ↓ | şikayet kuyruğu |
| `items` | `status` ↑ + `type` ↑ + `createdAt` ↓ ; `status` ↑ + `type` ↑ + `expiresAt` ↑ | sayfalı liste, sayım |
| `audit_logs` | `createdAt` ↓ ; `actorId` ↑ + `createdAt` ↓ | günlük ekranı |
Anahtar kelime araması: `keywords` üzerinde `array-contains` (tek kelime) + istemci tarafı süzme.

## 6. Başlangıç (tohum) verisi
`role_permissions` (4 rol) · `categories` (≈9) · `districts` (**Malatya'nın 13 ilçesi**, K-6) · `drop_off_points` (birkaç örnek) · `app_settings/global`. Tohum veri yönetici ekranından veya bir kerelik betikle yüklenir; ayrıntı `docs/modules/reference-data.md`.

## 7. Uygulama durumu (2026-12-28)
§3'teki koleksiyonların tümü kodlandı ve kuralları yayında; tek istisna `notifications`: bildirimler istemcide talep, eşleşme, teslim ve mesajlardan türetilir, yalnız okunan kimlikler `notification_state/{uid}` belgesinde tutulur. Kural testi: `test_rules/rules_test.py`. `items`, sorgu indeksleri `firestore.indexes.json` içinde.

## 8. Açık kararlar
| No | Soru | Önerim |
|---|---|---|
| D-1 | `item_photos` ayrı koleksiyon | **Karar: ayrı koleksiyon** (K-1 onaylandı) |
| D-4 | Storage mı, Firestore base64 mı? | **Fotoğraf için Firestore base64 uygulandı (2026-12-21)**; Storage teyitsiz/faturalandırma kapalı. Ses de Firestore base64 (`messages.inlineAudio`) |
| D-2 | `users.phone` tutulsun mu (KVKK)? | İsteğe bağlı + varsayılan gizli |
| D-3 | `messages` alt koleksiyon mu, üst düzey mi? | Alt koleksiyon (konuşma bazlı kural kolaylığı) |

### `saved_searches/{uid}` (`modules/saved-search.md`)
`entries` (en çok 5: `type`, `categoryId?`, `categoryName?`, `districtId?`, `districtName?`, `createdAt`), `updatedAt`.

### `handovers/{id}/codes/receipt` (`modules/claims-handover.md` "Teslim kodu")
`code` (6 hane), `createdAt`. Teslim belgesine bulanın girdiği `receiptCode` yazılır.

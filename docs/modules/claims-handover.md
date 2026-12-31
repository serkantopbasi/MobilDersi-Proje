# Modül 05 – Eşleşme, Sahiplik Talebi ve Teslim (`claims-handover`)

> Durum (2026-12-28): **Kodlandı; kurallar ve indeksler yayında. Talep → teslim akışı kural testi ve simülatörle denendi; gerçek cihazda denenmedi.** Ayrıntılı prompt: [`docs/prompts/claims-handover.md`](../prompts/claims-handover.md).
> Kaynaklar: `02` §3 (US-20…24), §4, §5.1, §5.3, §5.4, §7 · `04` §3.9–3.11, §4, §5 · `05` S-13…S-16, S-22, S-23 · `03` ADR A-6, A-8.

## 1. Amaç ve kapsam
Bulunan bir eşyanın gerçek sahibine **doğrulanarak** ulaştırılması: eşleşme önerisi → sahiplik talebi (kanıtla) → bulanın incelemesi → **moderatör kararı** → teslim planı → iki taraf onayı → moderatör kapanışı.
- **Kapsam içi:** `matches`, `claims`, `handovers` koleksiyonları ve kuralları · S-13 Eşleşme önerileri · S-14 Talep oluştur · S-15 Taleplerim / Gelen talepler · S-16 Teslim planı · S-22 Talep ve eşleşme incelemesi · S-23 Teslim doğrulama/kapatma · `items` kurallarına `active → matched → returned` geçişleri · S-07 ilan detayına "Bu benim" eylemi · gezinti ve ana sayfa kartları.
- **Kapsam dışı (sonraki modüller):** mesajlaşma (talebe bağlı sohbet `messaging-notifications`'ta; bu modülde "Mesaj yaz" düğmesi **yok**) · bildirim yazımı (kararlar bildirim üretmez; modül gelince eklenir) · `audit_logs` (moderatör kararlarının günlüğü sonradan eklendi: `modules/admin.md` §7) · şikayet · fotoğraf.

## 2. Veri
| Koleksiyon | Kimlik | Not |
|---|---|---|
| `matches` | `{lostItemId}_{foundItemId}` | `04` §3.9 + yeni `lostOwnerId`, `foundOwnerId` (kural ve sorgu kolaylığı) |
| `claims` | `{itemId}_{claimantId}` | `04` §3.10 (bir kullanıcı bir ilana **tek talep**) |
| `handovers` | `claimId` (1–1) | `04` §3.11 + yeni `participants` (list: `[finderId, ownerId]`), `directApproved` (bool), yeni durum `planning` |
Yeni koleksiyon yok; var olan üç koleksiyon ilk kez kodlanır (kodlanan koleksiyon 6 → **9**). Dizinler ve kurallar prompt §4'tedir.

## 3. Akış ve durum makineleri
```
claims:    pending ──moderatör──► approved | rejected          pending ──talep eden──► withdrawn
handovers: planning ──taraf: yöntem+nokta──► scheduled ──moderatör──► completed        (planning|scheduled ──moderatör──► cancelled)
items:     active ──talep onayı──► matched ──teslim kapanışı──► returned               (teslim iptali: matched ──► active)
matches:   suggested ──moderatör──► confirmed | dismissed
```
1. **Eşleşme (US-20):** moderatör bir ilanı **onaylarken** istemci karşı türdeki yayındaki ilanlarla puanlar (`02` §5.4: kategori 40 + ilçe 30 + mahalle 10 + tarih 0–20 + kelime 0–10, **≥ 60**) ve `matches` kayıtlarını `suggested` yazar. Cloud Functions yok; hesap bu istemcidedir. Eşleşme yazımı hata verirse **ilan onayı geri alınmaz** (onay önce yapılır, eşleşme en iyi çaba ile).
2. **Talep (US-21):** `found` ve `active` ilanda, ilan sahibi **olmayan** `user/moderator/admin` "Bu benim" ile kanıt (10–500) yazar. `viewer` talep açamaz.
3. **Bulanın incelemesi (US-22):** ilan sahibi gelen talepte yalnız `finderNote` yazar (öneri: uygun/değil); **karar vermez**.
4. **Moderatör kararı:** `pending → approved/rejected` (`decisionNote`; ret için 3–300 zorunlu). **Onayda tek batch:** talep `approved` + ilan `active → matched` + `handovers/{claimId}` `planning` yazılır. Aynı ilanda başka bekleyen talepler `pending` kalır, moderatör tek tek reddeder (otomatik toplu ret yok; `Bilinen sınırlar`).
5. **Teslim planı (US-23):** taraflardan biri yöntemi seçer: **teslim noktası** (aktif nokta zorunlu; varsayılan) veya **doğrudan buluşma** (yalnız moderatör `directApproved = true` yaptıktan sonra ilerler, K-4). Plan kaydedilince `planning → scheduled`; planı değiştirmek onayları sıfırlar.
6. **İki taraf onayı (US-24):** `finderConfirmed` ve `ownerConfirmed`'ı her taraf yalnız **kendisi** için `true` yapar (teslim gerçekleşince). İkisi de `true` ise moderatör "Teslimi tamamla": `handover completed` + ilan `matched → returned` **tek batch**.
7. **İptal:** moderatör `planning/scheduled` teslimi iptal edebilir → `handover cancelled` + ilan `matched → active` + talep `rejected` (`decisionNote` zorunlu), tek batch.
8. Teslim noktası pasifleşse bile eski teslimde adı gösterilir (denormalize `dropOffPointName`).

## 4. Roller ve ekranlar
| Ekran | Kim | Özet |
|---|---|---|
| S-07 (güncelleme) | giriş yapan | `found + active` ilanda sahibi değilse **"Bu benim"** (viewer'a gizli); kendi talebi varsa durum rozeti |
| S-13 Eşleşme önerileri | user, moderator, admin | Kendi **kayıp** ilanlarıma gelen `suggested/confirmed` eşleşmeler, puan + nedenler; karta dokununca bulunan ilan detayı |
| S-14 Talep oluştur | aynı | Kanıt alanı (10–500), sayaç, hassas veri uyarısı; gönder → S-15 |
| S-15 Taleplerim / Gelen talepler | aynı | İki sekme; durum rozeti; gelen talepte kanıt + "Not yaz" (finderNote); onaylı talepte "Teslim planı" |
| S-16 Teslim planı | teslim tarafları | Yöntem, teslim noktası seçici (aktif, ilçe filtreli), zaman, iki onay anahtarı, durum şeridi |
| S-22 Talep ve eşleşme incelemesi | moderator, admin | Bekleyen talepler (en eski önce) + `suggested` eşleşmeler (puan ↓); onay/ret/kapat |
| S-23 Teslim doğrulama | moderator, admin | `scheduled` teslimler; doğrudan buluşma onayı, tamamla, iptal |
**Gezinti:** Moderasyon sekmesi bu modülle **sekmeli** olur (İlanlar · Talepler · Eşleşmeler · Teslimler; ilan kuyruğu S-21 ilk sekme olarak kalır). Ana sayfa: user/moderator/admin'e "Taleplerim" (yakında → gerçek), "Eşleşme önerilerim" kartı; moderatöre "Bekleyen talepler" kartı.

## 5. Hata ve kenar durumları
Aynı ilana ikinci talep → "Bu ilana zaten talepte bulundunuz." (kimlik çakışması) · kendi ilanına talep → engellenir (istemci + kural) · ilan artık `active` değil → "Bu ilan artık talep almıyor." · talep onaylanırken ilan zaten `matched` ise batch başarısız olur, moderatöre "İlan başka bir talebe verilmiş" gösterilir · teslim noktası pasif/silinmiş → seçilemez, eskisi adıyla görünür · çevrimdışı → yazma açık hata verir (`02` §6) · engelli hesap hiçbir yazma yapamaz · `viewer` taleple ilgili hiçbir şey görmez.

## Bilinen sınırlar
- Eşleşme puanı **istemcide**, yalnız onay anında hesaplanır; sonradan açılan/yeniden onaylanan ilanlar için bayat kalabilir. Kural, puanın doğruluğunu **zorlayamaz** (moderatör/admin yazabilir, kullanıcı yazamaz).
- Bulan kişi, talep edenin kimliğini/iletişimini görmez; iletişim yalnız onaylı süreçte ve **mesajlaşma modülü gelince** mümkün olur. O zamana kadar taraflar yalnız teslim planı üzerinden koordine olur.
- Aynı ilandaki rakip talepler otomatik reddedilmez; moderatör elle kapatır.
- Kayıp ilan sahibi ilanı, teslimde otomatik `returned` olmaz (yalnız bulunan ilan); eşleşme `confirmed` ise kayıp ilanın kapatılması sonraki karar (Açık madde A-2).
- Moderatör **kendi** talebini/ilanını onaylayabilir (items'taki bilinçli sınırla tutarlı; tek hesapla deneme).
- Kurallar yayında; `getAfter` ile çok belgeli doğrulamalar kural testinde sınanır.
- Talebi olan kullanıcı, ilan `matched/returned` olunca ilan belgesini **okuyamaz** (kural eklenmedi); ekranlar bu yüzden denormalize `itemTitle` kullanır. Eşleşme önerisinden açılan ilan yayında değilse "İlan bulunamadı" görünür.
- Eşleşme yazımı tek tek yapılır (batch değil): biri kural reddine takılırsa diğerleri yazılır.

## 6. İlişkiler
Girdi: `items` (durum, tür, sahip), `reference-data` (`drop_off_points`, ilçe/kategori), `auth` (rol, `isBlocked`). Çıktı: `messaging-notifications` (talep/karar/teslim bildirimleri, talebe bağlı sohbet), `moderation` (günlük, şikayet), `reports-statistics` (çözülme oranı = `returned` / yayınlanan **bulunan** ilan; `modules/reports-statistics.md` K-R4).

## 7. Test özeti
`claim_core_test` (puan, kimlik, doğrulayıcı, model; 23) · `claims_provider_test` (35) · `claims_screens_test` (talep formu, Taleplerim/Gelen, teslim planı, eşleşme önerileri, "Bu benim" matrisi; 38) · `claim_review_test` (moderasyon sekmeleri, talep/teslim kararları, onay→eşleşme; 22). Mevcut `dashboard`/`drop_off_points` testleri yeni kartlar için güncellendi. **Kurallar otomatik test EDİLMEDİ** (emülatör kurulu değil); prompt §9'daki Rules Playground listesi işaretsizdir. **Cihazda denenmedi.**

## Açık maddeler
- **A-1 (kapandı, 2026-12-19):** `matches`/`claims`/`handovers` ek alanları `04` §3.9–3.11 ve §5'e işlendi.
- **A-2:** Eşleşme `confirmed` olunca kayıp ilan da kapansın mı? (Öneri: ilk sürümde hayır.)
- **A-3:** Moderatörün kendi talebini onaylaması engellensin mi? (Öneri: ilk sürümde hayır, `items` ile tutarlı.)

## Teslim kodu (US-28, 2026-12-31)
- **Yalnız doğrudan buluşmada.** Teslim noktasında iki taraf aynı anda bulunmadığı için kod yoktur.
- Eşyanın sahibi (talep eden) teslim ekranında 6 haneli kodu görür; buluşmada bulana söyler.
- Bulan "teslim ettim" derken kodu girer; yanlışsa onay yazılmaz.
- Veri: `handovers/{id}/codes/receipt` = `{code, createdAt}`; yalnız sahibi okur ve bir kez oluşturur.
- **Sınır:** deneme sayısı sınırlanmaz (kuralda sayaç yok). Sahibi teslim ekranını hiç açmadıysa kod yoktur.
- Test: TK-T1…T3, kural testi.

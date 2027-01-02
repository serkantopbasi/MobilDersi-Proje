# 02 – Fonksiyonel Gereksinimler

> Durum: **Taslak v2 (2026-12-17)** – §9'daki kararlar kullanıcıyla netleştirildi ve işlendi; sonraki açık maddeler §10'da.
> Bu doküman, `docs/modules/*.md` ve `docs/prompts/*.md` dosyalarının **tek gereksinim kaynağıdır**. Çelişki olursa bu doküman esastır.

## 1. Ürün tanımı
**Bulan Var** (Malatya Kayıp Eşya Takip), Malatya'daki kayıp ve bulunan eşyaların ilan olarak paylaşıldığı; ilanların moderatör onayından geçerek yayınlandığı, eşleştirildiği ve sahibine **güvenli şekilde** teslim edildiği mobil uygulamadır.

**Çözdüğü problem:** Kayıp eşya sahipleri ile eşyayı bulanlar birbirini bulamıyor; bulunan eşya kime ait olduğu doğrulanmadan teslim edilirse sahtekârlığa açık.
**Ana değer:** Doğrulanmış sahiplik + denetlenen teslim + ilçe/kategori bazlı arama.

## 2. Roller
| Rol (`users.role`) | Tanım | Nasıl atanır |
|---|---|---|
| `admin` | Sistem yöneticisi: kullanıcı/rol, tanımlar, raporlar, günlük | Yalnızca başka bir yönetici (ilk yönetici Firebase konsolundan) |
| `moderator` | İçerik ve süreç denetçisi: ilan onayı, talep ve teslim doğrulama, şikayet | Yalnızca yönetici |
| `user` | Standart kullanıcı: ilan açar, talep eder, mesajlaşır | Kayıtta otomatik |
| `viewer` | Salt okunur hesap: yalnızca görüntüler | Yalnızca yönetici (ör. kurum ziyaretçisi) |
| *(misafir)* | **Girişsiz** ziyaretçi: yayındaki ilanların özetini görür | Rol değil, oturum yokluğu |

Kural: **Yetki yalnızca üst rolden atanır**; kullanıcı kendi rolünü yazamaz (`firestore.rules`).
`moderator` ve `admin`, `user`'ın tüm yetkilerini de taşır (üst küme).

## 3. Kullanıcı hikâyeleri (öncelik: M=Mutlaka, S=Sonra)
### Kimlik
| No | Hikâye | Ö |
|---|---|---|
| US-01 | Kullanıcı olarak e-posta/şifre ile kayıt olurum | M ✔ |
| US-02 | Kullanıcı olarak giriş/çıkış yaparım, oturumum korunur | M ✔ |
| US-03 | Şifremi unutursam sıfırlama e-postası alırım | M ✔ |
| US-04 | Profilimi (ad, ilçe, telefon göster/gizle) görür ve düzenlerim | M |
| US-05 | Misafir olarak girişsiz ilanlara göz atarım *(uygulandı 2026-12-20, `prompts/guest-access.md`; kurallar yayınlandı)* | S |
| US-06 | Kişisel verilerimin nasıl işlendiğini ve ne kadar saklandığını uygulamada okurum (KVKK aydınlatma metni) | M |
| US-07 | Hesabımı ve kişisel verilerimi uygulamadan silerim (`modules/account.md`) | M |

### İlan
| No | Hikâye | Ö |
|---|---|---|
| US-10 | **Kaybettim** ilanı açarım (başlık, kategori, açıklama, kaybolduğu ilçe/mahalle, tarih, fotoğraf) | M |
| US-11 | **Buldum** ilanı açarım (aynı alanlar + eşyanın şu an nerede olduğu) | M |
| US-12 | İlanlarımı listeler, düzenler, kapatır veya silerim (yalnızca yayında olmayanları silerim) | M |
| US-13 | İlanlar listesini kayıp/bulunan sekmelerine göre görürüm | M |
| US-14 | İlanları kategori, ilçe, tarih aralığı ve anahtar kelimeyle ararım/filtrelerim | M |
| US-15 | İlan detayını görürüm; iletişim bilgisi yalnızca onaylı süreçte açılır | M |
| US-18 | Konumlu ilanları haritada görürüm (`modules/location.md`) | S |
| US-17 | Yayındaki bir ilanı başka uygulamalardan paylaşırım (`modules/items.md`) | S |
| US-16 | İlanı favorilere eklerim | S |
| US-17 | Uygunsuz/sahte ilanı şikayet ederim | M |

### Eşleşme, talep ve teslim
| No | Hikâye | Ö |
|---|---|---|
| US-20 | Kayıp ilanıma uyan bulunan ilanlar için **eşleşme önerisi** görürüm | M |
| US-21 | Bulunan bir eşya için **sahiplik talebi** açar, kanıt (ayırt edici özellik) yazarım | M |
| US-22 | Bulan kişi olarak gelen talepleri görür, kanıtı inceler, kabul/ret öneririm | M |
| US-23 | Teslim yöntemini seçerim: **teslim noktasına bırakma** veya doğrudan buluşma | M |
| US-24 | Teslim iki taraf onayıyla tamamlanır; tamamlanan teslim arşivlenir | M |
| US-28 | Doğrudan teslimde bulan kişi, eşyanın sahibindeki **teslim kodunu** girmeden "teslim ettim" diyemez | S |
| US-25 | Talep sürecinde karşı tarafla **metin mesajı** ile yazışırım (gün ayırıcı, gönderildi/okundu, başarısızsa yeniden dene) | M |
| US-26 | Aynı konuşmada **sesli mesaj** (en çok 60 sn) kaydeder, gönderir ve dinlerim | M |
| US-27 | Konuşma listesinde son mesajı ve okunmamış sayısını görürüm | M |

### Bildirim
| No | Hikâye | Ö |
|---|---|---|
| US-33 | Aradığım tür/kategori/ilçede yeni ilan yayınlanınca uygulama içinde haber alırım (`modules/saved-search.md`) | S |
| US-30 | Uygulama içi bildirim listemi görür, okundu işaretlerim | M |
| US-31 | Cihaza push bildirimi alırım | S (ücretsiz plan kısıtı, bkz. §7) |
| US-32 | Sohbette kötüye kullanımı şikayet ederim | S |

### Moderasyon (`moderator`)
| No | Hikâye | Ö |
|---|---|---|
| US-40 | Onay bekleyen ilanları inceler, onaylar veya gerekçeyle reddederim | M |
| US-41 | Sahiplik taleplerini ve eşleşmeleri inceler, onaylar/reddederim | M |
| US-42 | Teslimleri doğrular, tamamlandı olarak kapatırım | M |
| US-43 | Şikayetleri inceler, ilanı kaldırır veya şikayeti reddederim | M |
| US-45 | Şikayet edilen sohbeti inceler, şikayeti sonuçlandırırım | S |
| US-44 | Teslim noktalarını yönetirim (ekle/düzenle/pasif) | S |

### Yönetim (`admin`)
| No | Hikâye | Ö |
|---|---|---|
| US-50 | Kullanıcıları listeler, arar, rol atar, hesabı engeller/açarım | M |
| US-51 | Kategori, ilçe, mahalle, teslim noktası tanımlarını yönetirim | M |
| US-52 | Rol-yetki tablosunu merkezi olarak görür/düzenlerim | M |
| US-53 | İstatistik ve raporları (ilan sayıları, çözülme oranı, ilçe dağılımı) görürüm | M |
| US-54 | İşlem günlüğünü (kim neyi ne zaman yaptı) inceler, filtrelerim | M |
| US-55 | Uygulama ayarlarını (ilan geçerlilik süresi vb.) yönetirim | S |

## 4. Yetki matrisi
**Harf anlamı:** C = oluştur, R = oku, U = güncelle, D = sil. "kendi" = kaydın sahibi. "—" = yetki yok.
Tüm kurallar **backend'de** (`firestore.rules`) zorunlu kılınır; arayüzde gizleme tek başına yetki sayılmaz.

| Kaynak (koleksiyon) | Misafir | `viewer` | `user` | `moderator` | `admin` |
|---|---|---|---|---|---|
| `users` | — | R kendi | R kendi · U kendi (yalnız ad/ilçe/telefon) | R tümü | CRUD tümü (rol ataması dahil) |
| `role_permissions` | — | R | R | R | CRUD |
| `categories`, `districts`, `neighborhoods` | R | R | R | R | CRUD |
| `drop_off_points` | R | R | R | CRU | CRUD |
| `items` (ilanlar) | R yalnız `active` | R yalnız `active` | C · R `active` + kendi · U kendi (onay öncesi/kapatma) · D kendi (yalnız `pending`/`rejected`) | R tümü · U durum (onay/ret/kaldır) | CRUD tümü |
| `item_photos` | R (aktif ilanın) | R (aktif ilanın) | C/D kendi ilanının | R tümü · D | CRUD |
| `matches` | — | — | R kendi ilanlarına ait | CRU | CRUD |
| `claims` | — | — | C · R kendi talebi ve kendi ilanına gelenler · U kendi (geri çekme) | R tümü · U karar | CRUD |
| `handovers` | — | — | R kendi · U kendi onayı | CRU | CRUD |
| `conversations`, `messages` | — | — | CR yalnız **katılımcısı olduğu** | R (şikayet incelemesinde) | R |
| `notifications` | — | R kendi | R kendi · U kendi (okundu) | C (hedef kullanıcıya) · R kendi | CRUD |
| `favorites` | — | — | CRD kendi | CRD kendi | CRD kendi |
| `reports` (şikayet) | — | — | C · R kendi | RU karar | CRUD |
| `audit_logs` | — | — | — | C (kendi eylemi) · R | CR (**silinemez/değişmez**) |
| `app_settings` | — | R | R | R | CRUD |

> **Not (referans veri modülü):** `categories`, `districts`, `neighborhoods`, `drop_off_points` için yöneticiye **silme (D) verilmedi**; kayıtlar pasifleştirilir (`03` A-6). `role_permissions` yönetimi yönetici modülüne taşındı.

**Değişmezler (invariants):**
1. Hiç kimse başkası adına kayıt oluşturamaz (`createdBy == request.auth.uid`).
2. `users.role` yalnızca `admin` tarafından değişir.
3. `audit_logs` kayıtları oluşturulduktan sonra **güncellenemez ve silinemez** (kimse, yönetici dahil).
4. İlan durum geçişleri yalnızca §5'teki izinli geçişlerdir.
5. Engellenmiş (`users.isBlocked == true`) kullanıcı hiçbir yazma işlemi yapamaz.

## 5. İş kuralları
### 5.1 İlan yaşam döngüsü (`items.status`)
```
pending ──onay──▶ active ──eşleşme/talep onayı──▶ matched ──teslim tamam──▶ returned
   │                 │                                                          
   └──ret──▶ rejected    ├──sahibi kapatır──▶ closed       (süre dolarsa ▶ expired)
                         └──moderatör kaldırır──▶ removed
```
| Geçiş | Kim yapar |
|---|---|
| `pending → active / rejected` | moderatör, yönetici |
| `active → matched` | moderatör (talep/eşleşme onayıyla) |
| `matched → returned` | moderatör (teslim doğrulamasıyla) |
| `active → closed` | ilan sahibi |
| `active → removed` | moderatör, yönetici (şikayet veya kural ihlali) |
| `active → expired` | istemci tarafı denetimle (bkz. §7) |
| `active (süresi dolmuş) → pending` | ilan sahibi (yeniden yayınlama; yeniden moderatör onayı, 2026-12-25) |
| `rejected → pending` | ilan sahibi (düzenleyip yeniden gönderir) |

### 5.2 İlan kuralları
- Başlık 3–80, açıklama 10–1000 karakter. Kategori ve ilçe **zorunlu**; mahalle isteğe bağlı.
- Kaybolma/bulunma tarihi **gelecekte olamaz**; en fazla 1 yıl öncesi.
- Fotoğraf **isteğe bağlı**, en çok 3 adet; yüklemeden önce istemcide küçültülüp sıkıştırılır (uzun kenar ≤ 1280 px, ≤ 300 KB). **Karar K-1: fotoğraf ilk sürümde vardır.**
- Form uyarısı: "Eşyanın ayırt edici bir özelliğini fotoğrafta ve açıklamada göstermeyin; talep edenden doğrulama için kullanılacak."
- Bir kullanıcı **en çok 5 `pending` ilan** tutabilir (spam sınırı).
- Kayıp ilanında **kimlik/kart numarası, IBAN, telefon vb. kişisel veri yazılmamalıdır**; istemci uyarı gösterir (KVKK gözetimi). Telefon yalnızca profil izniyle ve onaylı süreçte paylaşılır.
- İlan geçerlilik süresi **60 gün** (K-5 onaylandı; `app_settings.itemValidityDays` ile yönetici değiştirebilir). Süre dolunca sahibi yeniden yayınlayabilir.

### 5.3 Talep ve teslim kuralları
- Aynı kullanıcı aynı ilana **tek aktif talep** açabilir.
- Talep, ilan türü `found` olan ilana yapılır. Talep metni (ayırt edici özellik) 10–500 karakter.
- Bulan kişi talebi **inceler**, ancak nihai karar **moderatöre** aittir (sahtekârlık önlemi).
- Teslim yöntemi: (a) **Teslim noktasına bırakma** – varsayılan, daha güvenli; (b) **doğrudan buluşma** – desteklenir (K-4), ama yalnızca moderatör onayıyla başlar.
- Teslim iki taraf onayıyla (`ownerConfirmed` ve `finderConfirmed`) **ve** moderatör kapanışıyla tamamlanır.
- Tamamlanan teslim ve ilgili ilanlar `returned` olur; mesajlaşma salt okunur arşive geçer.

### 5.4 Eşleşme
Yeni `active` ilan oluşunca, karşı türdeki ilanlarla kategori **aynı**, ilçe **aynı**, tarih farkı ≤ 14 gün koşuluyla puanlanır (kategori 40 + ilçe 30 + mahalle 10 + tarih yakınlığı 0–20 + ortak anahtar kelime 0–10). **Puan ≥ 60** ise `matches` kaydı `suggested` olarak yazılır; moderatör onaylar/reddeder. Hesap istemci tarafında yapılır (§7).

### 5.5 Güvenlik ve kötüye kullanım
- Bir ilan **3 farklı kullanıcıdan şikayet** alırsa otomatik `under_review` (moderatör kuyruğunda öne çıkar).
- Engellenen kullanıcı giriş yapabilir ama yalnızca "Hesabınız engellendi" ekranını görür.
- Moderatör ve yönetici yayındaki ilanı **gerekçe yazarak** kaldırabilir; gerekçe ilan sahibine gösterilir (`modules/moderation.md` §5).
- Moderatör bir sohbeti **yalnız katılımcılardan biri şikayet ettiyse ve şikayet açıkken** okuyabilir (mesaj yazamaz); şikayet sonuçlanınca erişim kapanır (`modules/moderation.md` §6).
- Tüm moderatör/yönetici eylemleri `audit_logs`'a yazılır.

### 5.6 Kişisel veri saklama (KVKK)
- Canlı konum en geç paylaşım süresi (60 dk) dolunca karşı tarafa kapanır; teslim kapanınca silinir.
- İlan konumu, ilan yayından kalkınca (kapatma, iade, kaldırma) silinir.
- Ayrıntı ve sınırlar: `modules/privacy.md`.

## 6. Fonksiyonel olmayan gereksinimler
| Alan | Gereksinim |
|---|---|
| Platform | Android ve iOS (iOS ≥ 15), Flutter |
| Çevrimiçi | Tüm veri Firebase'de; çevrimdışıyken yazma yapılamaz, açık hata mesajı gösterilir (yöntem ve sınırlar: `03` §4) |
| Güvenlik | Yetki backend'de; şifre/log sızıntısı yok; kişisel veri asgari (KVKK gözetimi) |
| Performans | Liste ekranları sayfalı (20'şer kayıt); ilk liste ≤ 2 sn (iyi ağda) |
| Erişilebilirlik | Dokunma hedefi ≥ 48 dp, %200 yazı büyütme, ekran okuyucu etiketleri |
| Dil | Yalnızca Türkçe |
| Kalite | `flutter analyze` sıfır uyarı; her modülün birim/widget testleri |
| Süreç (PDD) | Önce doküman, sonra kod; her modül için `docs/prompts/*.md` ve süreç kaydı |

## 7. Kısıtlar ve alınan teknik kararlar
- **Cloud Functions yok** (Firebase projesinde faturalandırma kapalı). Bu yüzden: eşleşme hesabı, ilan süresi dolumu ve şikayet sayacı **istemci tarafında** yapılır; bütünlük **güvenlik kuralları ve işlemler (transaction)** ile korunur. Bunun sınırı: yetkili bir istemci olmadan arka plan işi çalışmaz. (Karar kaydı: `03-technical-architecture.md` §6.)
- **Push bildirim (US-31) ilk sürüme girmez**: FCM gönderimi sunucu gerektirir. İlk sürümde **uygulama içi bildirim** vardır.
- **Sesli mesaj:** basılı tut–kaydet, sola kaydırarak iptal, süre sayacı, ≤ 60 sn, mikrofon izni reddedilirse açıklayıcı mesaj. Kullanıcıya "Sesli mesajlar şikayet halinde moderatörce incelenebilir" uyarısı gösterilir. Gerçek cihazda denenmelidir (iOS simülatörü sınırlı).
- Mesajlar düzenlenemez/silinemez (moderasyon izi). "Yazıyor…" göstergesi ilk sürümde yok.
- **Fotoğraf/ses depolama:** Firebase Storage tercih edilir. Proje faturalandırması kapalı olduğundan Storage açılamazsa yedek yöntem: sıkıştırılmış veriyi Firestore'a metin (base64) olarak yazmak (fotoğraf ≤ ~300 KB, ses ≤ ~400 KB; belge sınırı 1 MB). **Uygulanan: Firestore base64 (fotoğraf ve ses).**
- İlanlar haritada görülebilir (US-18; OpenStreetMap, API anahtarı gerekmez). İlçe/mahalle seçimi liste ile yapılır. (Önceki "harita yok" kararı 2026-12-31'de kullanıcı isteğiyle değişti.)

## 8. Modül planı (PDD sırası)
| Sıra | Modül dokümanı (`docs/modules/`) | Kapsadığı hikâyeler |
|---|---|---|
| 1 | `authentication.md` ✔ (giriş/kayıt yazıldı) | US-01…03 |
| 2 | `navigation-dashboard.md` | rol bazlı menü, ana sayfa |
| 3 | `reference-data.md` | kategori, ilçe, mahalle, teslim noktası (okuma + yönetici yönetimi), `role_permissions` |
| 4 | `items.md` — US-14 tarih aralığı filtresi ✔, yeniden yayınlama ✔, sunucu sayfalaması ✔, favoriler ✔ (simülatörde denendi) | US-10…16 |
| 5 | `claims-handover.md` ✔ (kod + test; kurallar yayınlandı) | US-20…24 |
| 6 | `messaging-notifications.md` — M-1 yazılı mesaj ✔ (kurallar yayınlandı) | US-25, US-26, US-27, US-30 ✔ (US-26 cihazda denenmedi) |
| 7 | `moderation.md` — MD-1 şikayet ✔, MD-2 görünüm ✔, MD-3 gerekçeyle kaldırma ✔ (kural yayınlandı), MD-4 sohbet şikayeti ✔ (kural yayınlandı) | US-40…43 |
| 8 | `admin.md` — A-1 kullanıcılar ✔, A-2 işlem günlüğü ✔, A-3 ayarlar ✔, A-4 roller ✔ (kod + test; kurallar yayınlandı), A-5 moderatör işlem günlüğü ✔ (kod + test; kural yayınlandı, canlıda denenmedi) | US-50…55 |
| 11 | `privacy.md` — KVKK aydınlatma metni ve konum saklama süresi ✔ (kod + test; kural yayınlandı) | US-06 |
| 12 | Aşama 16–20 (2026-12-31): hesap silme (`account.md`), teslim kodu (`claims-handover.md`), kayıtlı arama (`saved-search.md`), ilan paylaşma (`items.md`), harita (`location.md`) ✔ kod + test; kural yayınlandı, cihazda denenmedi | US-07, US-17, US-18, US-28, US-33 |
| — | Aşama 8 (2026-12-25): favoriler (US-16), moderatörün günlük okuması (§4), yayındaki ilanlarda sunucu sayfalaması (§6) ✔ kod + test; kural ve indeksler `mobilders-app`'e yayınlandı | US-16, US-54 |
| 9 | `profile-settings.md` — P-1 profil düzenleme ✔ (kod + test; kural yayınlandı), P-2 teslimde telefon paylaşımı ✔ (kod + test; kural yayınlandı) | US-04, ayarlar |
| 10 | `reports-statistics.md` — R-1 istatistik ekranı ✔ (simülatörde açıldı; canlı veriyle denenmedi). `audit_logs` ekranı `admin` A-2'de yapıldı | US-53 |

## 9. Kararlar
| No | Konu | Karar (2026-12-17) |
|---|---|---|
| K-1 | Fotoğraf | **Var** (≤ 3, isteğe bağlı). Depolama yöntemi Storage erişimine bağlı (§7) |
| K-2 | Mesajlaşma | **Var**, yalnız talebe bağlı; profesyonel özellikler (US-25…27) + **sesli mesaj** (US-26) |
| K-3 | Misafir görüntüleme | **Sonraya bırakıldı** (US-05, S) |
| K-4 | Doğrudan buluşma | **Var**, yalnız moderatör onayıyla |
| K-5 | İlan geçerlilik süresi | **60 gün**, yönetici değiştirebilir |
| K-6 | Şehir | **Malatya**; ilçeler: Battalgazi, Yeşilyurt, Akçadağ, Arapgir, Arguvan, Darende, Doğanşehir, Doğanyol, Hekimhan, Kale, Kuluncak, Pütürge, Yazıhan (2026-12-25'te Büyükşehir Belediyesi listesiyle karşılaştırıldı) |
| K-7 | Uygulama adı | **Bulan Var** |

## 10. Açık maddeler
- **Fotoğraf/ses depolama (kapandı):** Storage kullanılmadı; Firestore base64 uygulandı.
- **Açık:** gerçek cihaz ve Android denemesi (`device-test.md`) · teslim noktalarının kurumlardan teyidi · KVKK aydınlatma metninin hukukçu incelemesi (`modules/privacy.md` §3).
- Teslim noktası ve mahalle verisi (2026-12-25): mahalleler TurkiyeAPI'den (719, yalnız Malatya); teslim noktaları kurum sitelerinden, teyit edilene dek pasif (`modules/reference-data.md` "Gerçek veri").

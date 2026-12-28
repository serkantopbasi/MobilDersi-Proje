# Modül: admin

> Durum (2026-12-28): **Kodlandı; kurallar yayında, kural testi ve simülatörle denendi; gerçek cihazda denenmedi.** Gereksinim: US-50…55. Veri: `04` §3.1, §3.17.

## 1. Aşamalar
| Adım | İçerik | Durum |
|---|---|---|
| A-1 | Kullanıcılar: liste, arama, rol atama, engelle/aç (US-50) | ✔ kod + test |
| A-2 | İşlem günlüğü ekranı ve filtre (US-54) | ✔ kod + test |
| A-3 | Uygulama ayarları (US-55) | ✔ kod + test |
| A-4 | Rol-yetki tablosu (US-52) | ✔ kod + test |

US-51 (tanımlar) `reference-data` modülünde tamamlandı; US-53 (istatistik) `reports-statistics` modülündedir.

## 2. A-1
- **Kim:** yalnız `admin` (engelsiz).
- **Liste:** ada göre sıralı; ad veya e-posta ile arama; "Tümü / rol / Engelli" süzgeci.
- **Rol atama:** dört rolden biri, onaylı. **Engelle / engeli kaldır:** onaylı.
- **Koruma:** yönetici kendi rolünü ve engelini değiştiremez (kendini kilitlemesin).
- **Etki:** engellenen kullanıcı "engellendi" ekranını görür ve hiçbir yazma yapamaz; rol değişikliği anında yansır.
- **Günlük:** her değişiklik aynı toplu işlemde `audit_logs` kaydı yazar (`user.role_change`, `user.block`, `user.unblock`); kayıt değiştirilemez ve silinemez.
- **Kurallar:** yönetici başkasının yalnız `role`, `isBlocked`, `updatedAt` alanlarını değiştirir; `audit_logs` yalnız yönetici okur; oluşturma kuralı için §7.
- **Sınır:** günlük kaydının yazılmasını uygulama sağlar; kurallar rol değişikliğinde kaydı zorunlu kılamaz. Kullanıcı hesabı silme yoktur (Cloud Functions yok).

## 3. Test
A-T1 sağlayıcı arama/süzgeç · A-T2 rol değiştirme ve onay · A-T3 engelle/aç · A-T4 kendi kartında eylem yok · A-T5 yetkisiz rol göremez · A-T6 hata iletisi · A-T7 küçük ekran ×2 taşma yok.

## 4. A-2: İşlem günlüğü
- **Kim:** `admin` ve `moderator` (Aşama 8, `02` §4); salt okunur. Moderatör Moderasyon ekranının üstündeki günlük düğmesinden açar; tüm kayıtları görür.
- **Liste:** en yeni 200 kayıt; işlem, hesap, yapan kişi, tarih-saat; rol değişikliğinde eski → yeni.
- **Süzgeç:** işlem türü, tarih (tümü / bugün / son 7 gün), kişi adı. Ad bulunamazsa "Bilinmeyen kullanıcı".
- **Sınır:** 200'den eski kayıtlar gösterilmez. Moderatör ve tanım işlemleri §7 (A-5) ile eklendi.
- **Kural:** `audit_logs` okuma `isModerator()` (moderatör veya admin).
- **Test:** A-T8 süzgeçler · A-T9 kart içeriği · A-T10 yetki · A-T11 küçük ekran ×2 taşma yok.

## 5. A-3: Uygulama ayarları
- **Kim:** yalnız `admin` değiştirir; girişli herkes okur. Belge: `app_settings/global` (yoksa varsayılanlar).

| Ayar | Sınır | Varsayılan | Etkisi |
|---|---|---|---|
| İlan geçerlilik süresi (gün) | 7–360 | 60 | yeni/düzenlenen/onaylanan ilanın bitişi |
| Onay bekleyen ilan sınırı | 1–20 | 5 | yeni ilan formu (istemci) |
| Eşleşme için en düşük puan | 40–100 | 60 | eşleşme önerisi (istemci) |
| İncelemeye alan şikayet sayısı | 2–10 | 3 | şikayet işlemi **ve** kurallar |

- **Günlük:** kayıt aynı toplu işlemde `settings.update` olarak değişen alanlarla yazılır.
- **Yok:** `maintenanceMode` (etkisi kodlanmadığı için ekrana konmadı).
- **Sınır:** onay bekleyen ilan sınırı ve eşleşme puanı yalnız istemcide uygulanır. Eşik düşürülürse o sayıyı zaten aşmış ilan sonraki şikayette incelemeye alınır.
- **Test:** A-T12 varsayılana dönme · A-T13 form doğrulama ve kaydetme · A-T14 yetki · A-T15 günlük özeti · A-T16 taşma · A-T17 sağlayıcı güncel sınırı kullanır.

## 6. A-4: Roller ve yetkiler
- **Kim:** yalnız `admin` değiştirir; girişli herkes okur. Belge: `role_permissions/{rol}` → `screens`, `updatedBy`, `updatedAt`.
- **Düzenlenen:** rol bazında menü görünürlüğü. Açılıp kapatılabilenler: İlan Ver, Bildirimler, Moderasyon (rolde varsa). Ana Sayfa, İlanlar, Profil, Yönetim hep açıktır.
- **Etki:** alt çubuk ve aynı yere götüren ana sayfa kartları gizlenir; başka ekranlardaki düğmeler değişmez. Belge yoksa/okunamazsa hepsi görünür. Misafir etkilenmez.
- **Salt okunur:** her rolün yetki özeti. Gerçek yetki `firestore.rules`'tadır ve bu ekrandan değiştirilemez.
- **Şemadan fark:** `label`, `description`, `permissions` alanları yazılmaz (kurallar okumadığı için düzenlenmesi yanıltıcı olurdu).
- **Günlük:** `role.update` (önceki ve yeni menü listesi), aynı toplu işlemde.
- **Test:** A-T18 anahtar ve kaydetme · A-T19 kabukta gizlenme · A-T20 zorunlu menü ve günlük özeti · A-T21 yetki ve taşma.

## 7. A-5: Moderatör ve tanım işlemlerinin günlüğü
`02` §5.5 ("tüm moderatör/yönetici eylemleri `audit_logs`'a yazılır") gereği. Durum (2026-12-25): **kodlandı, testler geçti; kural `mobilders-app`'e yayınlandı**; emülatörde ve cihazda denenmedi.

| İşlem (`action`) | Hedef koleksiyon | Kim | `after` özeti |
|---|---|---|---|
| `item.approve`, `item.reject` | `items` | moderatör, admin | `title`, `status`, ret gerekçesi `note` |
| `report.uphold` (ilan kaldırıldı), `report.dismiss` | `items` | moderatör, admin | `title` |
| `claim.approve`, `claim.reject` | `claims` | moderatör, admin | `title`, `status`, `note` |
| `match.confirm`, `match.dismiss` | `matches` | moderatör, admin | `title`, `status` |
| `handover.approve_direct`, `handover.complete`, `handover.cancel` | `handovers` | moderatör, admin | `title`, iptal gerekçesi `note` |
| `drop_off_point.create`, `drop_off_point.update` | `drop_off_points` | moderatör, admin | `title`, `isActive` |
| `reference.create`, `reference.update` | `categories`, `districts`, `neighborhoods` | admin | `title`, `isActive` |
| `reference.seed` (varsayılan veri) | `reference` / `defaults` | admin | `count` |

- **Atomik:** kayıt, işlemle **aynı toplu işlem/transaction** içinde yazılır; biri reddedilirse ikisi de yazılmaz. Depo imzaları değişmez; yapan kişi depoya `actor` işlevi olarak verilir.
- **Günlüğe girmeyenler:** otomatik eşleşme önerisi yazımı (onayın yan etkisi) · kullanıcının kendi işlemleri (şikayet, teslim onayı, plan).
- **Ekran (S-29):** yeni türler süzgeçte; kartta "Kayıt: {başlık}" ve gerekçe; arama başlıkta da çalışır.
- **Kural:** moderatör yalnız kendi adına ve yalnız yukarıdaki moderatör eylemlerini yazar; okuma moderatör ve admin (§4); güncelleme/silme yok.
- **Sınırlar:** kurallar günlük yazımını **zorlayamaz** (değiştirilmiş istemci atlayabilir) ve kaydın gerçek bir işleme karşılık geldiğini doğrulamaz. Moderatör okuması Aşama 8'de eklendi (§4).
- **Yayın sırası:** bu sürümün moderatör işlemleri yeni kural **yayınlanmadan çalışmaz** (günlük yazımı reddedilir, işlem de geri alınır). Önce kural, sonra uygulama. Eski uygulama yeni kuralla çalışmaya devam eder.
- **Test:** A-T22 kayıt etiketleri, hedef ve gerekçe özeti · A-T23 ekranda yeni kayıt ve başlık araması · A-T24 küçük ekran ×2 taşma yok · A-T25 her `action` için kuralda karşılık var.
- **Çalıştırıldı (2026-12-25):** `test/staff_audit_test.dart` (A-T22…T25); tüm paket 638 test geçti, `flutter analyze` uyarısız. Depoların toplu yazımı Firestore'a bağlı olduğundan **otomatik test edilmedi**.

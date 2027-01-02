# Prompt: admin

## İstek (2026-12-24)
Kullanıcı: "Kaldığımız yerden devam edelim şimdi" (modül planında sıradaki: `admin`).

## A-1 komutu
`docs/modules/admin.md` §2: depo (toplu işlem + günlük) → sağlayıcı → kurallar → Kullanıcılar ekranı → testler. Yeni paket yok; kural yayını ayrı onayla.

## Prompt metni

> **Sonradan derlendi (2027-01-02).** Bu metin, modül şartnamesi ve çalışan koda bakılarak yazıldı; geliştirme sırasında aynen bu metin verilmedi. O sırada verilen komutlar: [`00-prompt-history.md`](00-prompt-history.md).

**Rol:** Sen kıdemli bir Flutter/Firebase geliştiricisisin. **Bulan Var** uygulamasının `admin` modülünü yaz. Önce [`00-common-rules.md`](00-common-rules.md) kurallarını ve [`../modules/admin.md`](../modules/admin.md) şartnamesini uygula.

### 1. Amaç ve kapsam
Yönetici kullanıcıları, rolleri, uygulama ayarlarını ve işlem günlüğünü yönetsin (`02` US-50, 52, 54, 55). Kullanıcı hesabı silme yöneticide yoktur.

### 2. Veri modeli ve koleksiyonlar
`users` (`role`, `isBlocked`), `audit_logs`, `app_settings/global`, `role_permissions/{rol}`. Alanlar ve sınırlar: şartname §2–7, `04`.

### 3. Ekranlar ve davranış
Yönetim ana ekranı; Kullanıcılar (arama, rol süzgeci, rol atama, engelle/aç, onaylı); İşlem günlüğü (işlem, tarih, kişi süzgeci, en yeni 200); Ayarlar (dört sayısal ayar, varsayılana dönme); Roller (rol başına menü anahtarları, salt okunur yetki özeti). Her listede yükleniyor, hata, boş durumları.

### 4. İşlemler ve iş kuralları
Yönetici kendi rolünü ve engelini değiştiremez. Her yönetici/moderatör eylemi, eylemle **aynı toplu işlemde** günlüğe yazılır; günlük değiştirilemez ve silinemez. Ayar sınırları: süre 7–360 gün, bekleyen ilan 1–20, eşleşme puanı 40–100, şikayet eşiği 2–10. Ana Sayfa, İlanlar, Profil, Yönetim menüleri kapatılamaz.

### 5. Backend iletişimi
`AdminUserRepository`, `AuditLogRepository`, `SettingsRepository`, `RolePermissionsRepository` → ilgili sağlayıcılar. Yazmalar `whenOnline` içinde.

### 6. Kimlik ve yetki
Ayar, rol ve kullanıcı yazmaları yalnız engelsiz `admin`; günlüğü `admin` ve `moderator` okur. Menü gizlemek yetki değildir: her koşul `firestore.rules`'ta tekrar edilir.

### 7. Hata yönetimi ve doğrulama
Yetkisiz rol ekranı göremez (`RoleGuard`). Sınır dışı ayar formda reddedilir. Kayıt hatası Türkçe iletiyle gösterilir; belge yoksa varsayılan kullanılır.

### 8. Diğer modüllerle ilişki
Gezinti (menü görünürlüğü), ilanlar (süre ve sınır), moderasyon (şikayet eşiği, günlük), istatistik.

### 9. Beklenen testler
A-T1…T25 (`admin_users_test`, `audit_log_test`, `settings_test`, `roles_test`, `staff_audit_test`) · kural testleri.

## Süreç kaydı
| Tarih | Kayıt |
|---|---|
| 2026-12-24 | Şartname yazıldı; kod bundan sonra. |
| 2026-12-24 | **A-1 kodu:** `AdminUserRepository` (toplu işlem + günlük), `AdminUsersProvider`, Kullanıcılar ekranı; `users` güncelleme kuralı daraltıldı, `audit_logs` kuralı eklendi. |
| 2026-12-24 | **Test:** `test/admin_users_test.dart` (A-T1…T7). Kurallar yalnız derlendi (`--dry-run`), emülatörde denenmedi; yayınlanmadı. |
| 2026-12-24 | **A-1 kuralı yayınlandı:** kullanıcı onayıyla (`users` güncelleme, `audit_logs`); canlıda rol değiştirme ve engelleme denenmedi. |
| 2026-12-24 | **A-2 (kullanıcı: "A-2'ye geç"):** `AuditLog` modeli, depo, sağlayıcı ve İşlem günlüğü ekranı; kural değişikliği yok. |
| 2026-12-24 | **Test:** `test/audit_log_test.dart` (A-T8…T11); tüm testler 605 geçti. |
| 2026-12-24 | **A-3 (kullanıcı: "A-3'e geç"):** `AppSettings`, depo, sağlayıcı, Ayarlar ekranı; süre/sınır/puan/eşik koddaki sabitler yerine ayardan okunur; `app_settings` kuralı ve şikayet eşiği kurala bağlandı. |
| 2026-12-24 | **Test:** `test/settings_test.dart` (A-T12…T17). Kurallar yalnız derlendi, yayınlanmadı. |
| 2026-12-24 | **A-3 kuralı yayınlandı:** kullanıcı onayıyla (`app_settings`, şikayet eşiği, günlükte `settings.update`); canlıda denenmedi. |
| 2026-12-24 | **A-4 (kullanıcı: "A-4'e geç"):** rol bazında menü görünürlüğü (`role_permissions`), yetki özeti, `role.update` günlüğü; `06` güncellendi. |
| 2026-12-24 | **Test:** `test/roles_test.dart` (A-T18…T21). Kurallar yalnız derlendi, yayınlanmadı. |
| 2026-12-24 | **A-4 kuralı yayınlandı:** kullanıcı onayıyla (`role_permissions`, günlükte `role.update`); canlıda denenmedi. |
| 2026-12-25 | **A-5 (kullanıcı: "Do step 3, then stop: Moderatör işlem günlüğü (kural değişikliği de gerekir)"):** eksik analizinde `02` §5.5'in yalnız yönetim işlemlerinde uygulandığı görüldü. Komut: `modules/admin.md` §7 → kural → depolar → günlük ekranı → testler → üst dokümanlar. Kural yayını ayrı onayla. |
| 2026-12-25 | **A-5 kodu:** `audit_entry.dart`; ilan, talep, eşleşme, teslim, şikayet ve tanım depoları kaydı aynı toplu işlemde yazar; `audit_logs` kuralı moderatör eylemlerine açıldı; günlük ekranına yeni türler, kayıt adı ve gerekçe. |
| 2026-12-25 | **Test:** A-T22…T25; tüm testler 638 geçti. Kurallar yalnız derlendi (`--dry-run`, `mobilders-app`); yayınlanmadı, emülatörde denenmedi. |
| 2026-12-25 | **A-5 kuralı yayınlandı:** kullanıcı onayıyla ("Kuralı yayınla"), `firebase deploy --only firestore:rules --project mobilders-app`; derleme hatasız. Canlıda moderatör işlemi henüz denenmedi. |

## Ek (Aşama 8): moderatör günlük okuması
`audit_logs` okuma `isModerator()`; `AuditLogScreen` moderatöre açık, girişi Moderasyon ekranının üst düğmesi (`docs/modules/admin.md` §4).

## Süreç kaydı
| Tarih | Olay |
|---|---|
| 2027-01-02 | **Kullanıcı: "PDD eksiklerini tamamla".** Prompt metni sonradan derlenip eklendi; kod değişmedi. |

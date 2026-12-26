# Prompt: admin

## İstek (2026-12-24)
Kullanıcı: "Kaldığımız yerden devam edelim şimdi" (modül planında sıradaki: `admin`).

## A-1 komutu
`docs/modules/admin.md` §2: depo (toplu işlem + günlük) → sağlayıcı → kurallar → Kullanıcılar ekranı → testler. Yeni paket yok; kural yayını ayrı onayla.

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

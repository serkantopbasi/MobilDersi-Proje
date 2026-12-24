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

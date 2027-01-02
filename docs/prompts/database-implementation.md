# PROMPT – Veritabanı uygulaması

> **Sonradan derlendi (2027-01-02).** Çalışan projeye bakılarak yazıldı; geliştirme sırasında aynen bu metin verilmedi. O sırada verilen komutlar: [`00-prompt-history.md`](00-prompt-history.md).

**Rol:** Sen Firestore veri modeli ve güvenlik kuralı yazan kıdemli bir geliştiricisin. [`00-common-rules.md`](00-common-rules.md) ve [`../04-database-design.md`](../04-database-design.md) geçerlidir.

## Koleksiyonlar (uygulanan)
- **Ana (19):** `users`, `role_permissions`, `app_settings`, `categories`, `districts`, `neighborhoods`, `drop_off_points`, `items`, `item_photos`, `favorites`, `matches`, `claims`, `handovers`, `conversations`, `reports`, `chat_reports`, `notification_state`, `saved_searches`, `audit_logs`.
- **Alt:** `conversations/{id}/messages`, `handovers/{id}/live_locations`, `handovers/{id}/contacts`, `handovers/{id}/codes`.
- `04` §3.14'teki `notifications` yazılmaz.

## Bütünlük
- Alanlar ve tipler `04` §3'e göre; kurallar izinli alanları, tipleri, durum geçişlerini ve sunucu zamanını denetler.
- Birlikte değişmesi gereken belgeler tek toplu işlem ya da transaction ile yazılır.
- İş kayıtları silinmez, `status` ile kapatılır; istisna kişisel veri silme (`account`, `privacy`).
- Açıkça izin verilmeyen her yol kapalıdır.

## CRUD ve sorgu
- Her koleksiyonun deposu `lib/repositories/` içindedir; modeller bozuk veride çökmez.
- Yayındaki ilanlar 20'şer sayfalanır; bileşik dizinler `firestore.indexes.json`'dadır.

## Kabul
Kural testi (`test_rules/rules_test.py`) izinli ve reddedilen durumları sınar ve geçer.

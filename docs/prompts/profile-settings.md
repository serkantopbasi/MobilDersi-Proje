# Prompt: profile-settings

## İstek (2026-12-24)
Kullanıcı: "Profile geç".

## P-1 komutu
`docs/modules/profile-settings.md` §2: model → depo → kurallar → düzenleme ekranı → ilan formunda ilçe önerisi → testler. Yeni paket yok; kural yayını ayrı onayla.

## Süreç kaydı
| Tarih | Kayıt |
|---|---|
| 2026-12-24 | **P-1:** şartname, `ProfileRepository`, düzenleme ekranı, `users` kendi profil kuralı (viewer artık düzenleyemez), ilan formunda ilçe önerisi. |
| 2026-12-24 | **Test:** `test/profile_test.dart` (P-T1…T5); tüm testler 620 geçti. Kurallar yalnız derlendi, yayınlanmadı. |
| 2026-12-24 | **P-1 kuralı yayınlandı:** kullanıcı onayıyla (kendi profil güncellemesi); canlıda kaydetme denenmedi. |

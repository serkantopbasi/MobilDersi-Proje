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
| 2026-12-25 | **P-2 (kullanıcı: "Do step 5, then stop: Telefon paylaşımı, istenirse favoriler"):** komut: `modules/profile-settings.md` §4 → kural → depo → sağlayıcı → teslim ekranı kartı → testler → üst dokümanlar. Favoriler "istenirse" olduğundan yapılmadı. |
| 2026-12-25 | **P-2 kodu ve testi:** `ContactRepository`, `ContactShareProvider`, teslim ekranında "Telefon" kartı, `contacts` kuralı. P-T6…T10; tüm testler 653 geçti. Kural yalnız derlendi; yayın ayrı onay bekliyor. |
| 2026-12-25 | **P-2 kuralı yayınlandı:** kullanıcı onayıyla ("Kuralı yayınla"), `firebase deploy --only firestore:rules --project mobilders-app`; derleme hatasız. Canlıda paylaşım henüz denenmedi. || 2026-12-25 | **Aşama 6:** P-2 emülatörde ve simülatörde denendi (paylaşım, karşı tarafın görmesi); canlıda ve gerçek cihazda denenmedi. |

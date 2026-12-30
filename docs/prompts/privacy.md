# PROMPT – KVKK aydınlatma metni ve konum saklama süresi

> Üretim sırası: `modules/privacy.md` → `02` → kurallar → depo → sağlayıcı → ekranlar → testler → üst dokümanlar.

Bulan Var'a (Flutter + Firebase, Cloud Functions yok) KVKK aydınlatma ekranı ve konum saklama kuralları ekle. Metin uygulamanın gerçek davranışını anlatsın; doğrulanmayan bir şey yazılmasın. Davranış: `modules/privacy.md` §1–3. Kural yayını ayrı onayla.

## Süreç kaydı
| Tarih | Olay |
|---|---|
| 2026-12-30 | **Kullanıcı: "14. adımı yap 15'e karışma".** Şartname yazıldı. |
| 2026-12-30 | **Kod:** `core/privacy_notice.dart`, `screens/legal/privacy_screen.dart`, kayıt ve profil bağlantısı, ilan konumunu silen yazmalar, canlı konum okuma/silme kuralı ve artık temizliği. **Test:** KV-T1…T3 (`test/privacy_test.dart`), tüm paket 683; kural testi 162/162. Kural yayınlanmadı, cihazda denenmedi. |
| 2026-12-30 | **Kural yayınlandı:** kullanıcı onayıyla ("Yayınla, deneme yapma"), `firebase deploy --only firestore:rules --project mobilders-app`; derleme hatasız. Canlıda denenmedi. |

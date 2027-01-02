# Prompt: profile-settings

## İstek (2026-12-24)
Kullanıcı: "Profile geç".

## P-1 komutu
`docs/modules/profile-settings.md` §2: model → depo → kurallar → düzenleme ekranı → ilan formunda ilçe önerisi → testler. Yeni paket yok; kural yayını ayrı onayla.

## Prompt metni

> **Sonradan derlendi (2027-01-02).** Bu metin, modül şartnamesi ve çalışan koda bakılarak yazıldı; geliştirme sırasında aynen bu metin verilmedi. O sırada verilen komutlar: [`00-prompt-history.md`](00-prompt-history.md).

**Rol:** Sen kıdemli bir Flutter/Firebase geliştiricisisin. **Bulan Var** uygulamasının `profile-settings` modülünü yaz. Önce [`00-common-rules.md`](00-common-rules.md) kurallarını ve [`../modules/profile-settings.md`](../modules/profile-settings.md) şartnamesini uygula.

### 1. Amaç ve kapsam
Kullanıcı profilini düzenlesin ve isterse telefonunu yalnız teslimin karşı tarafına göstersin (`02` US-04, §5.2).

### 2. Veri modeli ve koleksiyonlar
`users/{uid}`: `displayName`, `districtId`, `phone`, `phoneVisible`, `updatedAt`. `handovers/{id}/contacts/{uid}` = `{phone, updatedAt}`.

### 3. Ekranlar ve davranış
Profil ekranı; **Profili düzenle** formu; teslim ekranında "Telefonumu paylaş / Paylaşımı durdur" kartı ve karşı tarafın numarası ("Kopyala").

### 4. İşlemler ve iş kuralları
Ad 2–60 karakter; telefon `05XXXXXXXXX` (boşluk, tire, `+90` sadeleştirilir); paylaşım varsayılan kapalı ve telefon yoksa hep kapalı. Numara ancak profil izni **ve** düğmeye basma ile yazılır; teslim `planning/scheduled` değilse paylaşılmaz.

### 5. Backend iletişimi
`ProfileRepository`, `ContactRepository` → `ContactShareProvider`. Yazmalar `whenOnline` içinde.

### 6. Kimlik ve yetki
Yalnız kendi profili (`user`, `moderator`, `admin`; `viewer` salt okur). İletişim belgesini yalnız teslim katılımcıları, izin sürdükçe okur.

### 7. Hata yönetimi ve doğrulama
Alan altı doğrulama iletileri; kayıt hatası Türkçe; paylaşım izni yoksa açıklama ve "Profili düzenle".

### 8. Diğer modüllerle ilişki
Teslim (`claims-handover`), ilan formu (ilçe hazır seçili), gizlilik, hesap silme.

### 9. Beklenen testler
P-T1…T10 (`profile_test`, `contact_share_test`) · kural testleri.

## Süreç kaydı
| Tarih | Kayıt |
|---|---|
| 2026-12-24 | **P-1:** şartname, `ProfileRepository`, düzenleme ekranı, `users` kendi profil kuralı (viewer artık düzenleyemez), ilan formunda ilçe önerisi. |
| 2026-12-24 | **Test:** `test/profile_test.dart` (P-T1…T5); tüm testler 620 geçti. Kurallar yalnız derlendi, yayınlanmadı. |
| 2026-12-24 | **P-1 kuralı yayınlandı:** kullanıcı onayıyla (kendi profil güncellemesi); canlıda kaydetme denenmedi. |
| 2026-12-25 | **P-2 (kullanıcı: "Do step 5, then stop: Telefon paylaşımı, istenirse favoriler"):** komut: `modules/profile-settings.md` §4 → kural → depo → sağlayıcı → teslim ekranı kartı → testler → üst dokümanlar. Favoriler "istenirse" olduğundan yapılmadı. |
| 2026-12-25 | **P-2 kodu ve testi:** `ContactRepository`, `ContactShareProvider`, teslim ekranında "Telefon" kartı, `contacts` kuralı. P-T6…T10; tüm testler 653 geçti. Kural yalnız derlendi; yayın ayrı onay bekliyor. |
| 2026-12-25 | **P-2 kuralı yayınlandı:** kullanıcı onayıyla ("Kuralı yayınla"), `firebase deploy --only firestore:rules --project mobilders-app`; derleme hatasız. Canlıda paylaşım henüz denenmedi. || 2026-12-25 | **Aşama 6:** P-2 emülatörde ve simülatörde denendi (paylaşım, karşı tarafın görmesi); canlıda ve gerçek cihazda denenmedi. |
| 2027-01-02 | **Kullanıcı: "PDD eksiklerini tamamla".** Prompt metni sonradan derlenip eklendi; kod değişmedi. |

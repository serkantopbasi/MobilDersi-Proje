# PROMPT – KVKK aydınlatma metni ve konum saklama süresi

> Üretim sırası: `modules/privacy.md` → `02` → kurallar → depo → sağlayıcı → ekranlar → testler → üst dokümanlar.

Bulan Var'a (Flutter + Firebase, Cloud Functions yok) KVKK aydınlatma ekranı ve konum saklama kuralları ekle. Metin uygulamanın gerçek davranışını anlatsın; doğrulanmayan bir şey yazılmasın. Davranış: `modules/privacy.md` §1–3. Kural yayını ayrı onayla.

## Prompt metni

> **Sonradan derlendi (2027-01-02).** Bu metin, modül şartnamesi ve çalışan koda bakılarak yazıldı; geliştirme sırasında aynen bu metin verilmedi. O sırada verilen komutlar: [`00-prompt-history.md`](00-prompt-history.md).

**Rol:** Sen kıdemli bir Flutter/Firebase geliştiricisisin. **Bulan Var** uygulamasının `privacy` modülünü yaz. Önce [`00-common-rules.md`](00-common-rules.md) kurallarını ve [`../modules/privacy.md`](../modules/privacy.md) şartnamesini uygula.

### 1. Amaç ve kapsam
KVKK aydınlatma ekranı ve konum saklama süresi (`02` US-06, §5.6). Metin ders projesi taslağıdır, hukuki inceleme kapsam dışı.

### 2. Veri modeli ve koleksiyonlar
Metin `lib/core/privacy_notice.dart`. Silinen veriler: `items.location`, `handovers/{id}/live_locations/{uid}`. Yeni koleksiyon yok.

### 3. Ekranlar ve davranış
"KVKK Aydınlatma Metni" ekranı; kayıt ekranından girişsiz ve Profil'den açılır. Onay kutusu konmaz.

### 4. İşlemler ve iş kuralları
Metin uygulamanın gerçek davranışını anlatır. Canlı konum: paylaşım durunca, süre dolunca (≤ 60 dk) ya da teslim kapanınca silinir. İlan konumu: ilan yayından kalkınca aynı işlemde silinir.

### 5. Backend iletişimi
İlgili depolar silmeyi durum değişikliğiyle aynı yazmada yapar; `LiveLocationRepository.purge` artakalanı temizler. Zamanlanmış iş yoktur.

### 6. Kimlik ve yetki
Kurallar: süresi dolan canlı konumu karşı taraf okuyamaz; kapanan ilanda konum alanının silinmesine izin verilir.

### 7. Hata yönetimi ve doğrulama
Silme başarısız olursa işlem hata iletisiyle bildirilir; küçük ekran ve büyük yazıda metin kaydırılır.

### 8. Diğer modüllerle ilişki
Kimlik (kayıt), profil, ilanlar, konum, talep–teslim, hesap silme.

### 9. Beklenen testler
KV-T1…T3 (`test/privacy_test.dart`) · KV-T4 kural testleri.

## Süreç kaydı
| Tarih | Olay |
|---|---|
| 2026-12-30 | **Kullanıcı: "14. adımı yap 15'e karışma".** Şartname yazıldı. |
| 2026-12-30 | **Kod:** `core/privacy_notice.dart`, `screens/legal/privacy_screen.dart`, kayıt ve profil bağlantısı, ilan konumunu silen yazmalar, canlı konum okuma/silme kuralı ve artık temizliği. **Test:** KV-T1…T3 (`test/privacy_test.dart`), tüm paket 683; kural testi 162/162. Kural yayınlanmadı, cihazda denenmedi. |
| 2026-12-30 | **Kural yayınlandı:** kullanıcı onayıyla ("Yayınla, deneme yapma"), `firebase deploy --only firestore:rules --project mobilders-app`; derleme hatasız. Canlıda denenmedi. |
| 2027-01-02 | **Kullanıcı: "PDD eksiklerini tamamla".** Prompt metni sonradan derlenip eklendi; kod değişmedi. |

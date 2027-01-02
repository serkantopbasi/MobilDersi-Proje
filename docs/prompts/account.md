# PROMPT – Hesap silme

> Şartname: `modules/account.md`. Sıra: şartname → kural → depo → ekran → test.

## Prompt metni

> **Sonradan derlendi (2027-01-02).** Bu metin, modül şartnamesi ve çalışan koda bakılarak yazıldı; geliştirme sırasında aynen bu metin verilmedi. O sırada verilen komutlar: [`00-prompt-history.md`](00-prompt-history.md).

**Rol:** Sen kıdemli bir Flutter/Firebase geliştiricisisin. **Bulan Var** uygulamasının `account` modülünü yaz. Önce [`00-common-rules.md`](00-common-rules.md) kurallarını ve [`../modules/account.md`](../modules/account.md) şartnamesini uygula.

### 1. Amaç ve kapsam
Kullanıcı kendi hesabını ve kişisel verilerini uygulama içinden silebilsin (`02` US-07). Hesap dondurma ve geri alma kapsam dışı.

### 2. Veri modeli ve koleksiyonlar
Okunan/yazılan: `users`, `items`, `item_photos`, `claims`, `handovers` (yalnız okuma), `favorites`, `notification_state`, `saved_searches`. Yeni koleksiyon yok.

### 3. Ekranlar ve davranış
Profilde **Hesabımı sil** düğmesi. `DeleteAccountScreen`: ne silinip ne kalacağını anlat, şifreyi yeniden iste, geri alınamaz onayı al. İşlem sürerken düğme kilitli; başarıda ilk ekrana dön ve "Hesabınız silindi." de.

### 4. İşlemler ve iş kuralları
Sıra: şifre doğrula → engel denetle → onay → bekleyen talepleri geri çek → yayındaki ilanı kapat, konumunu ve fotoğraflarını sil → onay bekleyen/reddedilen ilanı sil → favoriler, bildirim durumu, kayıtlı aramalar, profil → giriş kimliği. Süren teslim varken silme yapılmaz. Karşı tarafın kaydı olan geçmiş veriler kalır.

### 5. Backend iletişimi
`AccountRepository` (`reauthenticate`, `blocker`, `deleteAccount`). Engel denetimi sunucudan okur. Yazmalar `whenOnline` içinde. Adımlar tek işlem değildir; yeniden çalıştırılabilir olsun.

### 6. Kimlik ve yetki
Yalnız engelli olmayan `user` rolü, yalnız kendi verisi. Kurallar: `users` silmeyi yalnız sahibine aç; fotoğraf silmeyi yalnız yayında olmayan kendi ilanında aç.

### 7. Hata yönetimi ve doğrulama
Boş şifre: "Şifrenizi girin." · yanlış şifre: "Şifre hatalı." · süren teslim: nedenini açıklayan ileti · diğerleri `dataErrorMessage`.

### 8. Diğer modüllerle ilişki
İlan, fotoğraf, talep–teslim, mesajlaşma, kayıtlı arama. Gizlilik metni (`privacy`) davranışla uyumlu olmalı.

### 9. Beklenen testler
AD-T1 engel iletisi · AD-T2 şifre ve onay akışı · AD-T3 düğme yalnız `user` rolünde · kural testleri (`test_rules/rules_test.py`).

## Süreç kaydı
| Tarih | Olay |
|---|---|
| 2026-12-31 | **Kullanıcı: "Sırası ile hepsini yapalım".** Kod ve AD-T1…T3 yazıldı; kural yayını beklemede. |
| 2026-12-31 | **Kural yayınlandı:** kullanıcı onayıyla ("Yayınla ve kur"), `mobilders-app`; derleme hatasız. Uygulama iPhone 13'e kuruldu; akış henüz denenmedi. |
| 2027-01-02 | **Kullanıcı: "PDD eksiklerini tamamla".** Prompt metni sonradan derlenip eklendi; kod değişmedi. |

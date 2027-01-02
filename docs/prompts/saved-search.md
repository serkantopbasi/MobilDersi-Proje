# PROMPT – Kayıtlı arama

> Şartname: `modules/saved-search.md`. Sıra: şartname → kural → depo → sağlayıcı → ekran → bildirim → test.

## Prompt metni

> **Sonradan derlendi (2027-01-02).** Bu metin, modül şartnamesi ve çalışan koda bakılarak yazıldı; geliştirme sırasında aynen bu metin verilmedi. O sırada verilen komutlar: [`00-prompt-history.md`](00-prompt-history.md).

**Rol:** Sen kıdemli bir Flutter/Firebase geliştiricisisin. **Bulan Var** uygulamasının `saved-search` modülünü yaz. Önce [`00-common-rules.md`](00-common-rules.md) kurallarını ve [`../modules/saved-search.md`](../modules/saved-search.md) şartnamesini uygula.

### 1. Amaç ve kapsam
Kullanıcı aradığı türden bir ilan yayınlanınca uygulama içinde haber alsın (`02` US-33). Push bildirim kapsam dışı.

### 2. Veri modeli ve koleksiyonlar
`saved_searches/{uid}` = `{entries: [{type, categoryId?, categoryName?, districtId?, districtName?, createdAt}], updatedAt}`. Model: `SavedSearch`; bozuk kayıt atlanır.

### 3. Ekranlar ve davranış
Profil → **Kayıtlı aramalar**: tür seçimi (Bulunan/Kayıp), kategori ve ilçe (isteğe bağlı, "Tümü"), **Aramayı kaydet**, kayıtlı aramaların listesi ve silme. Küçük ekranda ve büyük yazıda taşma olmasın.

### 4. İşlemler ve iş kuralları
En çok 5 arama; aynı filtre iki kez kaydedilmez. Bildirim yalnız **başkasının** `active` ilanı, arama kaydedildikten sonra yayınlandıysa üretilir.

### 5. Backend iletişimi
`SavedSearchRepository` (`watch`, `save`) → `SavedSearchProvider`. Bildirim, istemcide yüklü ilanlardan türetilir (`NotificationKind.savedSearch`); sunucuya bildirim yazılmaz.

### 6. Kimlik ve yetki
`viewer` ve misafir kullanamaz (düğme gizli). Kural: yalnız sahibi okur/yazar, `entries` ≤ 5, `updatedAt` sunucu zamanı, engelli yazamaz.

### 7. Hata yönetimi ve doğrulama
"Bu arama zaten kayıtlı." · "En çok 5 arama kaydedilebilir." · akış hatasında hata bandı · yazma sırasında düğmeler kilitli.

### 8. Diğer modüllerle ilişki
İlanlar (`items`), bildirimler (`messaging-notifications` §7), hesap silme (`account`).

### 9. Beklenen testler
KA-T1…T4 (`test/saved_search_test.dart`) · kural testleri.

## Süreç kaydı
| Tarih | Olay |
|---|---|
| 2026-12-31 | Kodlandı; KA-T1…T4 ve kural testi geçti; kural yayını bekliyor. |
| 2026-12-31 | **Kural yayınlandı:** kullanıcı onayıyla ("Yayınla ve kur"), `mobilders-app`; derleme hatasız. Uygulama iPhone 13'e kuruldu; akış henüz denenmedi. |
| 2027-01-02 | **Kullanıcı: "PDD eksiklerini tamamla".** Prompt metni sonradan derlenip eklendi; kod değişmedi. |

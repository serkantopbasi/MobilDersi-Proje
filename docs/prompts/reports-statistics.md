# Prompt: reports-statistics

## İstek (2026-12-25)
Kullanıcı: "Projemizi oku, PDD mantığı ile yapıyoruz; eksikleri incele, aşama aşama ilerleyelim." Ardından: "İşlemlerini yaparken PDD'yi de güncellemeyi unutma, hiyerarşiye de dikkat; aşama 1'den başlayalım."

## R-1 komutu
`docs/modules/reports-statistics.md` §2–4: hesap modeli → depo → sağlayıcı → ekran → girişler → testler; ardından `02`, `04`, `05`, `01` güncellenir. Yeni paket, koleksiyon ve kural yok.

## Prompt metni

> **Sonradan derlendi (2027-01-02).** Bu metin, modül şartnamesi ve çalışan koda bakılarak yazıldı; geliştirme sırasında aynen bu metin verilmedi. O sırada verilen komutlar: [`00-prompt-history.md`](00-prompt-history.md).

**Rol:** Sen kıdemli bir Flutter/Firebase geliştiricisisin. **Bulan Var** uygulamasının `reports-statistics` modülünü yaz. Önce [`00-common-rules.md`](00-common-rules.md) kurallarını ve [`../modules/reports-statistics.md`](../modules/reports-statistics.md) şartnamesini uygula.

### 1. Amaç ve kapsam
Yönetici ilan sayılarını, çözülme oranını ve dağılımları görsün (`02` US-53). Tarih aralığı raporu ve dışa aktarma kapsam dışı.

### 2. Veri modeli ve koleksiyonlar
Yalnız `items`. Model `ItemStats`. Yeni koleksiyon, dizin veya kural yok.

### 3. Ekranlar ve davranış
"İstatistik ve raporlar": özet kartları, çözülme oranı çubuğu, durum, ilçe ve kategori dağılımı; yükleniyor, hata+"Yeniden dene", boş durumları; "Yenile".

### 4. İşlemler ve iş kuralları
Yayınlanan = onaydan geçmiş tüm durumlar. Süresi geçmiş `active` ilan "Süresi doldu" sayılır. Çözülme oranı = `returned` / yayınlanan bulunan ilan; payda 0 ise "–".

### 5. Backend iletişimi
`StatsRepository` ilanları bir kez okur → `StatsProvider` cihazda sayar.

### 6. Kimlik ve yetki
Yalnız `admin` (`RoleGuard`); veri okuma yetkisi `items` kurallarından gelir.

### 7. Hata yönetimi ve doğrulama
Okuma hatası Türkçe iletiyle ve yeniden deneme düğmesiyle; bozuk kayıt ekranı çökertmez.

### 8. Diğer modüllerle ilişki
İlanlar, talep–teslim (`returned`), yönetim ve ana sayfa (giriş kartı).

### 9. Beklenen testler
RS-1…RS-9 (`test/statistics_test.dart`).

## Süreç kaydı
| Tarih | Kayıt |
|---|---|
| 2026-12-25 | Eksik analizi: US-53 ekranı ve modül dokümanı yoktu. Şartname yazıldı; kod bundan sonra. |
| 2026-12-25 | **R-1 kodu:** `ItemStats`, `StatsRepository`, `StatsProvider`, raporlar ekranı; Yönetim ve ana sayfadaki "Raporlar" kartları bağlandı ("yakında" kalktı). Yeni paket ve kural yok. |
| 2026-12-25 | **Test:** RS-1…RS-9b; tüm testler 630 geçti. Aynı turda `sensitive_data.dart` içindeki eski analiz uyarısı giderildi (davranış değişmedi). Cihazda ve gerçek veriyle denenmedi. |
| 2027-01-02 | **Kullanıcı: "PDD eksiklerini tamamla".** Prompt metni sonradan derlenip eklendi; kod değişmedi. |

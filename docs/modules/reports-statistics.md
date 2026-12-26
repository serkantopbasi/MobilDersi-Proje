# Modül: reports-statistics

> Durum (2026-12-25): **R-1 kodlandı ve otomatik testlerden geçti; cihazda ve gerçek veriyle denenmedi.** Gereksinim: US-53. Ekran: S-28. Veri: `04` §3.7.

## 1. Aşamalar
| Adım | İçerik | Durum |
|---|---|---|
| R-1 | İstatistik ve raporlar ekranı (ilan sayıları, çözülme oranı, ilçe ve kategori dağılımı) | ✔ kod + test |

İşlem günlüğü ekranı (S-29) `admin` modülünde A-2 olarak tamamlandı; burada yeniden yapılmaz.

## 2. R-1 kararları
- **Kim:** yalnız `admin` (`02` §2: raporlar yöneticinindir). Salt okunur.
- **Veri:** yalnız `items`. Teslim kapanışı ilanı `returned` yaptığından `claims`/`handovers` ayrıca okunmaz.
- **K-R1 Hesap istemcide:** ekran açılınca tüm ilanlar **bir kez** okunur ve cihazda sayılır; "Yenile" ile tekrar okunur. Canlı akış yok. Cloud Functions olmadığı için hazır sayaç tutulmaz.
- **K-R2 Yayınlanan:** onaydan geçmiş her ilan: `active`, `matched`, `returned`, `closed`, `removed`, `expired`, `under_review`. `pending` ve `rejected` sayılmaz.
- **K-R3 Süre dolumu:** `active` olup `expiresAt` geçmiş ilan "Süresi doldu" sayılır (`03` A-2).
- **K-R4 Çözülme oranı:** `returned` / **yayınlanan bulunan** ilan. Kayıp ilanları teslimle `returned` olmadığından (`modules/claims-handover.md` "Bilinen sınırlar") paydaya girmez; girseydi oran yanlış düşük çıkardı. Payda 0 ise oran "–".

## 3. Ekran (S-28)
- Özet kartları: toplam, kayıp, bulunan ilan · onay bekleyen, yayında, teslim edilen.
- Çözülme oranı: yüzde, çubuk ve "x / y bulunan ilan".
- Durum dağılımı: yalnız sayısı olan durumlar.
- İlçe ve kategori dağılımı: çoktan aza, eşitlikte Türkçe ada göre; satırda kayıp/bulunan ayrımı. Tüm durumlardaki ilanlar sayılır.
- Durumlar: yükleniyor · hata + "Yeniden dene" · boş ("Henüz ilan yok.") · dolu.
- **Girişler:** Yönetim ana ekranındaki ve ana sayfadaki "Raporlar" kartı.

## 4. Veri ve yetki
Yeni koleksiyon, alan, dizin veya kural **yok**. `items` kuralı moderatör/yöneticinin tüm ilanları okumasına zaten izin verir.

## 5. Bilinen sınırlar
- İlan sayısı kadar belge okunur; ders ölçeği için kabul edildi. Büyürse Firestore `count()` sorguları veya sayaç belgesi gerekir.
- Tarih aralığına göre rapor ve dışa aktarma yok.
- Adı değişmiş ilçe/kategori, ilandaki kopya adla görünür (`03` A-5); gruplama kimliğe göredir.

## 6. İlişkiler
Girdi: `items`. İlgili: `admin` (Yönetim ekranı, işlem günlüğü), `claims-handover` (`returned` durumu).

## 7. Test senaryoları
RS-1 sayımlar ve K-R2/K-R3 · RS-2 çözülme oranı ve sıfır payda · RS-3 dağılım sıralaması · RS-4 sağlayıcı yükleme, hata, yenileme · RS-5 ekran içeriği · RS-6 boş ve hata durumu · RS-7 yönetici olmayan göremez · RS-8 küçük ekran ×2 taşma yok · RS-9 girişler ekranı açar.

**Çalıştırıldı (2026-12-25):** `test/statistics_test.dart` (RS-1…RS-9) ve `dashboard_screen_test.dart` içindeki RS-9b; tüm paket 630 test geçti, `flutter analyze` uyarısız.

## 8. Uygulama notları
Kod: `lib/models/item_stats.dart`, `lib/repositories/stats_repository.dart`, `lib/providers/stats_provider.dart`, `lib/screens/admin/statistics_screen.dart`; `main.dart`, `AdminHubScreen`, `DashboardScreen` bağlandı.

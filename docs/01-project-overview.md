# 01 – Proje Genel Bakış

## Proje
**Bulan Var** (Malatya Kayıp Eşya Takip Uygulaması) – Malatya'da kaybolan ve bulunan eşyaların ilan olarak paylaşıldığı,
eşleştirildiği ve moderatör onayıyla sahibine teslim edildiği, Flutter + Firebase ile geliştirilen mobil uygulama.

## Teknoloji
- Flutter / Dart (hedef: Android, iOS)
- Firebase Authentication (e-posta + şifre)
- Cloud Firestore (merkezi veri kaynağı, güvenlik kuralları ile yetkilendirme)
- Durum yönetimi: `provider`

## Roller (rol bazlı yetkilendirme, backend kurallarıyla zorunlu)
| Rol | Yetki özeti |
|---|---|
| `admin` | Kullanıcı/rol yönetimi, kategori ve ilçe tanımları, istatistikler |
| `moderator` | İlan onay/kaldırma, eşleşme ve teslim doğrulama |
| `user` | İlan açar (kaybettim / buldum), kendi ilanını yönetir, sahiplik talebi, mesajlaşma |
| `viewer` | Giriş yapmış **salt okunur** hesap: yayındaki ilanları görüntüler (misafir/girişsiz görüntüleme 2026-12-20'de eklendi: oturumsuz ziyaretçi `viewer` deneyimiyle girer) |

"Kaybettim" ve "Buldum" ayrı rol değil, ilanın **türüdür**.
Kullanıcı kayıt olurken yalnızca `user` rolü alır; `moderator`/`admin` ataması yalnızca yönetici tarafından yapılır.

## Mimari katmanlar
`lib/models` → `lib/repositories` / `lib/services` (Firebase erişimi) → `lib/providers` (durum) → `lib/screens` (UI).
Ekranlar Firebase'e doğrudan erişmez; yalnızca provider üzerinden. Ayrıntı: `03-technical-architecture.md`.

## Durum
- [x] Firebase bağlantısı (Android/iOS), Firestore oluşturuldu
- [x] Kimlik doğrulama: giriş, kayıt, şifre sıfırlama (kod + 59 test; gerçek cihazda elle test bekliyor) – `docs/prompts/`
- [x] Gereksinimler, veri tasarımı (19 koleksiyon), ekran envanteri (30), mimari: **taslak v2** (`02`–`05`)
- [x] Rol bazlı gezinti ve ana sayfa – `docs/modules/navigation-dashboard.md` (kod + test; cihazda denenmedi)
- [x] Referans veriler (kod + 148 test): `docs/modules/reference-data.md`. kurallar yayında, test edilmedi
- [x] İlanlar (kod + 242 test): `docs/modules/items.md`. Kurallar ve dizinler 2026-12-19'da yayınlandı; cihazda uçtan uca denenmedi
- [x] Eşleşme, talep, teslim (`claims-handover`): kod + 360 test (toplam, önceki 242 dahil): `docs/modules/claims-handover.md`. Kurallar yayınlandı; talep→teslim akışı emülatörde denendi (`test-rules.md`), gerçek cihazda denenmedi
- [x] Konum (`location`): kodlandı, 37 test geçti (toplam 512); kurallar yayınlandı; konum doğrulama düzeltmesi yayınlandı (2026-12-25); simülatörde emülatörle denendi — `docs/modules/location.md`, `docs/prompts/location.md`
- [ ] Veri modeli kodu (9/19 koleksiyon kodlandı)
- [ ] Ekranlar (20/28 kodlandı)
- [x] Fotoğraf: kamera/galeri → Firestore base64 (`item_photos`, ≤ 3) kodlandı, 22 test geçti (toplam 534); kurallar yayınlandı; cihazda denenmedi — `docs/modules/photos.md`
- [x] İstatistik ve raporlar (`reports-statistics` R-1): kod + test (toplam 630); cihazda denenmedi — `docs/modules/reports-statistics.md`
- [x] İlanlarda tarih aralığı filtresi (US-14): kod + test (toplam 634); cihazda denenmedi — `docs/modules/items.md`
- [x] Moderatör işlem günlüğü (`admin` A-5): kod + test (toplam 638); kural yayınlandı (2026-12-25), cihazda denenmedi
- [x] Süresi dolan ilanı yeniden yayınlama ve 20'şerli gösterim: kod + test (toplam 645); kural yayınlandı (2026-12-25), cihazda denenmedi
- [x] Teslimde telefon paylaşımı (`profile-settings` P-2): kod + test (toplam 653); kural yayınlandı (2026-12-25), cihazda denenmedi. Favoriler (US-16) yapılmadı
- [x] Kapanış (aşama 6): kural testi 100/100 ve simülatörde uçtan uca deneme (`test-rules.md`); gerçek cihazda denenmedi
- [x] Aşama 7: simülatörde 8 uçtan uca senaryo (`integration_test/`, `test-rules.md` §3) geçti (2026-12-25)
- [x] Aşama 8: favoriler, moderatör günlüğü, sunucu sayfalaması; emülatörde sınandı, kural ve indeksler yayınlandı (2026-12-25); canlıda uygulama içinden denenmedi
- [x] Aşama 9: ilçe doğrulaması, 719 mahalle ve 4 pasif teslim noktası varsayılan veride; canlıya yükleme yöneticinin "Varsayılan verileri yükle" işlemiyle yapılacak
- [ ] Ses depolama yöntemi: Storage erişimi teyit bekliyor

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
- [x] Eşleşme, talep, teslim (`claims-handover`): kod + 360 test (toplam, önceki 242 dahil): `docs/modules/claims-handover.md`. **Kurallar ve 7 dizin yazıldı, derlendi, YAYINLANMADI; emülatör ve cihazda denenmedi**
- [x] Konum (`location`): kodlandı, 37 test geçti (toplam 512); **kurallar yayınlanmadı, cihazda denenmedi** — `docs/modules/location.md`, `docs/prompts/location.md`
- [ ] Veri modeli kodu (9/19 koleksiyon kodlandı)
- [ ] Ekranlar (20/28 kodlandı)
- [x] Fotoğraf: kamera/galeri → Firestore base64 (`item_photos`, ≤ 3) kodlandı, 22 test geçti (toplam 534); **kurallar yayınlanmadı, cihazda denenmedi** — `docs/modules/photos.md`
- [ ] Ses depolama yöntemi: Storage erişimi teyit bekliyor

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

## PDD doküman düzeni
Gereksinim (`02`) → modül şartnamesi (`modules/`) → prompt ve süreç kaydı (`prompts/`) → kod → test.
Komut günlüğü: `prompts/00-prompt-history.md` · Ortak kurallar: `prompts/00-common-rules.md` · Genel prompt'lar: `prompts/project-setup.md`, `database-implementation.md`, `testing.md`.
Bazı prompt metinleri 2027-01-02'de sonradan derlendi; dosyalarda belirtilmiştir.

## Durum (2026-12-28)
Ayrıntılı test kaydı: `test-rules.md`. "Simülatörde denendi" = yerel Firebase emülatörüne bağlı iOS simülatöründe.

- [x] Modüller kodlandı: kimlik, rol bazlı gezinti, referans veri, ilanlar (tarih filtresi, yeniden yayınlama, sunucu sayfalaması, favoriler), fotoğraf, konum, eşleşme–talep–teslim, mesajlaşma (yazılı ve sesli) ve uygulama içi bildirim, şikayet/moderasyon, yönetim (kullanıcı, günlük, ayarlar, roller), profil ve telefon paylaşımı, istatistik
- [x] Güvenlik kuralları ve indeksler `mobilders-app` projesine yayınlandı
- [x] Kural testi ve simülatörde uçtan uca senaryolar geçti
- [x] Veri: 9 kategori, 13 ilçe, 719 mahalle, 4 pasif teslim noktası varsayılan veride
- [x] Canlıya varsayılan veri yüklendi (2026-12-28)
- [x] İlk yönetici hesabı atandı (2026-12-28)
- [x] Aşama 16–20: hesap silme, teslim kodu, kayıtlı arama, ilan paylaşma, harita; kural yayınlandı, cihazda denenmedi (2026-12-31)
- [x] Aşama 14: KVKK aydınlatma metni ve konum saklama süresi; kural yayınlandı, cihazda denenmedi (2026-12-30)
- [x] Aşama 13: sohbet şikayeti ve moderatör incelemesi (kural yayınlandı; cihazda denenmedi)
- [x] Aşama 12: çevrimdışıyken yazma engellenip açık mesaj gösteriliyor; kod + test, cihazda denenmedi (2026-12-28)
- [x] Aşama 11: moderatör yayındaki ilanı gerekçeyle kaldırabiliyor; kural yayınlandı (2026-12-28), cihazda denenmedi
- [ ] Teslim noktalarının teyidi
- [ ] Gerçek cihazda elle deneme (`device-test.md`)
- [ ] Android'de deneme
- Kapsam dışı: push bildirim (US-31), Firebase Storage (fotoğraf ve ses Firestore'da base64)

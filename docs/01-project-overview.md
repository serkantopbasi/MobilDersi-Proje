# 01 – Proje Genel Bakış

## Proje
**Şehir Kayıp Eşya Takip Uygulaması** – Bir şehirde kaybolan ve bulunan eşyaların ilan olarak paylaşıldığı,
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
| `viewer` | Girişsiz/salt okunur: ilanları görüntüler |

"Kaybettim" ve "Buldum" ayrı rol değil, ilanın **türüdür**.
Kullanıcı kayıt olurken yalnızca `user` rolü alır; `moderator`/`admin` ataması yalnızca yönetici tarafından yapılır.

## Mimari katmanlar
`lib/models` → `lib/services` (Firebase erişimi) → `lib/providers` (durum) → `lib/screens` (UI).
Ekranlar Firebase'e doğrudan erişmez; yalnızca provider üzerinden.

## Durum
- [x] Firebase bağlantısı (Android/iOS), Firestore oluşturuldu
- [ ] Kimlik doğrulama (bkz. `docs/prompts/authentication.md`)
- [ ] Veri modeli (15+ koleksiyon) – `04-database-design.md`
- [ ] Ekranlar (15+) – `05-ui-ux-guidelines.md`

# Modül 02 – Rol Bazlı Gezinti ve Ana Sayfa (`navigation-dashboard`)

> Durum: **Kodlandı, otomatik testler geçti (93/93), cihazda denenmedi** (2026-12-17). Ayrıntılı prompt: [`docs/prompts/navigation-dashboard.md`](../prompts/navigation-dashboard.md).
> Kaynaklar: `02` §2, §4 · `05` §2–3 · `06` · `03` ADR A-8, A-9.

## 1. Amaç ve kapsam
Giriş yapan kullanıcıya **rolüne uygun** alt gezinme çubuğunu ve ana sayfayı gösterir; engellenmiş hesabı kısıtlar; henüz yazılmamış ekranlar için tutarlı "yakında" yer tutucusu sağlar.
- **Kapsam içi:** S-04 (engellenmiş hesap), S-05 (ana sayfa/panel), uygulama kabuğu (`AppShell`), rol→sekme eşlemesi (`RoleAccess`), `RoleGuard`, ortak `EmptyState`/`ComingSoon`, `AppUser.isBlocked`.
- **Kapsam dışı:** ilan, talep, mesaj, moderasyon, yönetim ekranlarının kendisi (kendi modüllerinde); Firestore'dan `role_permissions` okuma (reference-data modülü).

## 2. Veri
| Kaynak | Kullanım |
|---|---|
| `users/{uid}` | `role`, `displayName`, `isBlocked` (alan yoksa `false`) |
| `role_permissions` | **Bu modülde okunmaz**; yerine kodda `RoleAccess` sabiti (ADR A-9) |

Yeni koleksiyon yok. `firestore.rules` değişikliği **gerekmez** (`isBlocked` yalnız okunur; yazma yetkisi yönetici modülünde).

## 3. Davranış kuralları
1. Oturum yok → **misafir kabuğu** (alt çubuksuz tek sayfa: Ana Sayfa; İlanlar ayrı sayfa; `LoginScreen` yalnız kullanıcı isteyince açılır, [`prompts/guest-access.md`](../prompts/guest-access.md)). Oturum var, profil yükleniyor → yükleme göstergesi (mevcut `AuthGate`).
2. Profil `isBlocked == true` → **yalnızca** S-04; gezinme yok; tek eylem "Çıkış yap".
3. Aksi halde `AppShell`, kullanıcının rolüne göre sekmeleri kurar (`05` §2).
4. Rol bilinmiyorsa en kısıtlı rol (`viewer`) gibi davranılır (mevcut `UserRole` davranışı).
5. Sekme durumu korunur (`IndexedStack`); sekme değiştirmek ekranı sıfırlamaz.
6. Rol değişirse (yönetici değiştirdi) canlı profil akışı sayesinde gezinme **yeniden kurulur**; seçili sekme artık yoksa ilk sekmeye dönülür.
7. UI gizlemesi güvenlik değildir; her sekmenin gerçek erişimi kendi modülünün kurallarıyla korunur.

## 3.1 Görünüm: yüzen alt çubuk
Alt çubuk ekran dibine yapışık değil, **yüzen** bir karttır: kenarlardan 16 px içeride, köşe yarıçapı 28, yumuşak gölge, seçili sekmede hap biçimli gösterge, etiketler her zaman görünür. Renkler tema şemasından gelir (açık/koyu uyumlu). Ayrıntı: prompt §5.2.1.

Güncelleme (2026-12-20): çubuk cam efektli, ikonu sıçrayan, "İlan Ver" sekmesi turuncu hap olarak vurgulu ve dokunsal geri bildirimli hale geldi; sekme değişiminde gövde kısa süre solar ([`prompts/motion-navigation.md`](../prompts/motion-navigation.md)).

## 3.2 Görünüm: ana sayfa ve profil
> Güncel ana sayfa yapısı: [`prompts/home-redesign.md`](../prompts/home-redesign.md) — hero + arama hapı, Yayında/Kayıp/Bulunan istatistikleri (gerçek veri), hızlı işlemler, **son 3 ilan**, "Nasıl çalışır?" (staff hariç), misafirde davet bandı.

Ana sayfa, marka renginde **gradyanlı karşılama kartı** ("Merhaba, {ilk ad}", slogan, rol hapı) ve altında rol bazlı **iki sütunlu eylem ızgarası** gösterir; kartlar renkli ikon kutusu taşır (kayıp = turuncu vurgu, diğerleri teal/nötr). Geçici profil ekranı harf avatarı, ad/e-posta ve "Hesap" kartı gösterir. Davranış ve rol→kart eşlemesi değişmedi. Ayrıntı: [`prompts/visual-design.md`](../prompts/visual-design.md) §5.1, §5.3.

## 4. Rol → sekme tablosu
| Rol | Sekmeler (sıra) |
|---|---|
| `user` | Ana Sayfa · İlanlar · İlan Ver · Bildirimler · Profil |
| `viewer` | Ana Sayfa · İlanlar · Profil |
| *misafir* (oturumsuz) | `viewer` kartları; **alt çubuk ve Profil yok**; davet yalnız AppBar "Aramıza katıl" kapsülü/alt sayfası |
| `moderator` | Ana Sayfa · İlanlar · Moderasyon · Bildirimler · Profil |
| `admin` | Ana Sayfa · İlanlar · Yönetim · Bildirimler · Profil |

## 5. Hata ve kenar durumları
Profil belgesi yok (silinmiş) → "Profil bulunamadı" + çıkış. `isBlocked` yanlış tipte → `false` kabul. Çok dar ekran → etiketler tek satır, yüzen çubuk (`_FloatingNavBar`) taşmaz. Yazı %200 → çubuk yüksekliği esner.

## Bilinen sınırlar
- `isBlocked` şu an yalnızca **arayüzde** uygulanır: engelli kullanıcının yazma işlemlerini `firestore.rules` henüz kapatmıyor (diğer koleksiyonlar da henüz yok). Admin modülünde kurallara `isBlocked` kontrolü eklenecek (`02` §4 değişmez 5).
- Menü rol eşlemesi kodda sabit; Firestore `role_permissions` kaynağı reference-data modülünde gelecek.
- `AuthGate` (engelli → `BlockedScreen`) otomatik testle kapsanmıyor; cihazda elle doğrulanmalı.

## 6. İlişkiler
Girdi: `auth` (profil akışı). Çıktı: diğer tüm modüller sekme olarak buraya takılır (`items`, `notifications`, `moderation`, `admin`, `profile-settings`). Her yeni modül `RoleAccess` tablosuna kendi sekmesini ve yer tutucuyu değiştiren gerçek ekranı ekler.

## 7. Test özeti
Rol başına sekme listesi (4 rol) · bilinmeyen rol · engelli profil · rol canlı değişimi · sekme durumu korunur · ana sayfa kartları rolle değişir · yer tutucu. Ayrıntı ve numaralar prompt dokümanında.

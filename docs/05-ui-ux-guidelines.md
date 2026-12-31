# 05 – Arayüz / Deneyim Kılavuzu ve Ekran Envanteri

> Durum: **Taslak v3 (2026-12-20)** – görsel tasarım sistemi eklendi (§1, §5); kararlar işlendi (fotoğraf, sesli mesaj). Gereksinim kaynağı: `02`. Veri: `04`.
> **Hedef: en az 15 ekran.** Bu envanter **30 ekran numarası** içerir; ✔ = kodlandı.

## 1. Tasarım ilkeleri
- **Material 3**, logo ile uyumlu **teal (birincil) + turuncu (vurgu)** renk dili, **uygulama her zaman açık (beyaz zeminli) temada çalışır** — sistem koyu temasını izlemez (`MaterialApp.themeMode = ThemeMode.light`); `AppTheme.dark()` tanımlı kalır, ileride ayar olarak açılabilir. Değerler `lib/core/app_theme.dart` içindedir (`AppSpacing`, `AppTheme`); sabit renk yalnız orada bulunur. Ayrıntılı görsel şartname: `prompts/visual-design.md`. **Tüm sayfalar** beyaz zeminli ve sol üstte tek renkli (açık turkuaz) çeyrek daire süslüdür (`BrandBackground`, `prompts/visual-design.md` §5.7).
- **Hareket ilkeleri:** ölçülü ve hızlı (180–600 ms), `easeOutCubic`; ekranlar öğeleri sırayla solarak/kayarak getirir (`FadeSlideIn`, en çok 8 öğe), sekme değişiminde gövde solar, alt çubuk ikonu sıçrar. **Hareket azaltma tercihi tüm animasyonları kapatır.** Ayrıntı: `prompts/motion-navigation.md`.
- **Görünüm ilkeleri:** hafif turkuaz tonlu sayfa zemini; **gölgesiz, ince çizgili, 18 köşeli kartlar**; renkli yuvarlatılmış **ikon kutuları**; dolu (filled) girdi alanları; hap biçimli sekme/arama; ana sayfada gradyanlı karşılama kartı + iki sütunlu eylem ızgarası; boş durumlarda yuvarlak ikonlu `EmptyState`.
- Dil yalnızca Türkçe; hata mesajları kısa, suçlamayan, çözüm gösteren ("Şifre hatalı." yerine "E-posta veya şifre hatalı.").
- Dokunma hedefi ≥ 48 dp; birincil buton yüksekliği 52; içerik genişliği tablet/yatayda 420 dp ile sınırlı.
- Her liste ekranında **4 durum zorunlu**: yükleniyor (iskelet/spinner) · boş (açıklama + eylem) · hata (yeniden dene) · dolu.
- Her form: alan başına doğrulama (`autovalidateMode` **alan bazında**), ilk hatalı alana odak, gönderirken buton kilidi, kayıp veri uyarısı (`PopScope`).
- Geri dönüşü olmayan eylemler (sil, reddet, rol değiştir, engelle) **onay penceresi** ister.
- Rol kısıtlı ekranlar menüde **hiç görünmez**; yetkisiz doğrudan erişimde "Bu sayfaya erişim izniniz yok" ekranı (asıl koruma backend'dedir).

## 2. Gezinti yapısı
Oturum yoksa **misafir** alt çubuksuz tek sayfa (Ana Sayfa) görür; İlanlar arama alanından ayrı sayfa olarak açılır, `viewer` kartları görünür (login'e zorlanmaz; `prompts/guest-access.md`). Giriş sonrası `role_permissions/{rol}.screens` listesine göre **alt gezinme çubuğu** (en çok 4–5 sekme) + "Daha fazla" menüsü kurulur. Çubuk **yüzen beyaz kapsül** biçimindedir: yumuşak gölgeli, seçili sekmeye **kayan teal dolgulu** ve sıçrayan ikonlu; **"İlan Ver" çubuğun üstüne taşan turuncu yuvarlak düğmedir**; sekme değişimi dokunsal geri bildirim verir; etiketler her zaman görünür (ayrıntı: `prompts/motion-navigation.md` §6); renkler yalnızca temadan alınır (ayrıntı: `prompts/navigation-dashboard.md` §5.2.1).

| Rol | Alt sekmeler |
|---|---|
| `user` | Ana Sayfa · İlanlar · **＋ İlan Ver** · Bildirimler · Profil |
| `viewer` | Ana Sayfa · İlanlar · Profil *(ilan ver / talep / mesaj yok)* |
| *misafir* (oturumsuz) | `viewer` kartları, **alt çubuk ve Profil yok**; Ana Sayfa'da (AppBar kapsülü) "Giriş yap / Kayıt ol" daveti, ilan detayında talep için giriş daveti |
| `moderator` | Ana Sayfa · İlanlar · **Moderasyon** · Bildirimler · Profil |
| `admin` | Ana Sayfa · İlanlar · **Yönetim** · Bildirimler · Profil |

`moderator`/`admin` "İlan Ver" ve "Taleplerim" ekranlarına Profil menüsünden ulaşır (üst küme). Yönlendirme `go_router` ile; yetki koruyucusu (`redirect`) rol + `isBlocked` kontrol eder.

## 3. Ekran envanteri
Sütunlar: **Rol** = erişebilen roller (U user, V viewer, M moderator, A admin, G girişsiz). **Veri** = `04`'teki koleksiyonlar. **Modül** = `docs/modules/` dosyası.

### Kimlik
| # | Ekran | Rol | Veri | Modül | Durum |
|---|---|---|---|---|---|
| S-00 | Açılış (splash): beyaz zemin, ad + logo + yatay dolum çubuğu, ~2 sn, sonra giriş/ana sayfa | herkes | — | splash-screen (`prompts/splash-screen.md`) | ✔ |
| S-01 | Giriş | G | users | authentication | ✔ |
| S-02 | Kayıt | G | users | authentication | ✔ |
| S-03 | Şifre sıfırlama *(giriş içindeki akış)* | G | — | authentication | ✔ |
| S-04 | Engellenmiş hesap | herkes (engelliyse) | users | authentication | — |

### Ortak
| # | Ekran | Rol | Veri | Modül | Durum |
|---|---|---|---|---|---|
| S-05 | Ana sayfa / panel (hero + arama, canlı istatistik şeridi, role göre hızlı işlemler, son ilanlar, nasıl çalışır; ayrıntı `prompts/home-redesign.md`) | U V M A | items, claims, notifications | navigation-dashboard | geçici ✔ |
| S-06 | İlan listesi (hap Kayıp/Bulunan sekmeleri, arama, kategori/ilçe/tarih aralığı filtresi ve çipleri, 20'şer gösterim; canlı tür renkleri — `prompts/items-redesign.md`) ✔ | U V M A | items, categories, districts | items | ✔ |
| S-07 | İlan detayı (durum, bilgiler; sahip/moderatör eylemleri ✔; talep/şikayet/favori sonra) | U V M A | items, claims, matches | items | ✔ |
| S-08 ✔ | Bildirimler (okunmamış, tümünü okundu, alt çubuk rozeti) | U M A | mevcut kayıtlar + notification_state | messaging-notifications |
| S-09 | Profil ve ayarlar (ad, ilçe, telefon izni, çıkış) | U V M A | users | profile-settings | — |

### Kullanıcı (`user`, ve üst roller)
| # | Ekran | Rol | Veri | Modül |
|---|---|---|---|---|
| S-10 ✔ | İlan ver / düzenle (Kayıp–Bulundu seçimi, form, **≤ 3 fotoğraf** seçici (kamera/galeri; `modules/photos.md`), ayırt edici özellik uyarısı) | U M A | items, categories, districts, neighborhoods | items |
| S-11 ✔ | İlanlarım (durum rozetleri, düzenle/kapat/sil) | U M A | items | items |
| S-12 ✔ | Favorilerim | U M A | favorites, items | items |
| S-13 ✔ | Eşleşme önerileri (kayıp ilanım için) | U M A | matches, items | claims-handover |
| S-14 ✔ | Talep oluştur (kanıt formu) | U M A | claims | claims-handover |
| S-15 ✔ | Taleplerim ve gelen talepler (iki sekme) | U M A | claims | claims-handover |
| S-16 ✔ | Teslim planı (yöntem + teslim noktası seç, iki taraf onayı, isteğe bağlı telefon paylaşımı) | U M A | handovers, drop_off_points | claims-handover |
| S-17 | Mesaj listesi | U M A | conversations | messaging-notifications |
| S-18 | Sohbet (metin + sesli mesaj, gönderildi/okundu, gün ayırıcı, yeniden dene) | U M A | messages | messaging-notifications |
| S-19 | Teslim noktaları (liste, ilçe filtresi, detay; moderatör/admin ekler-düzenler) ✔ | U V M A | drop_off_points | reference-data |

### Moderatör (`moderator`, `admin`)
| # | Ekran | Veri | Modül |
|---|---|---|---|
| S-20 | Moderasyon paneli (kuyruk sayıları) | items, claims, reports, matches | moderation |
| S-21 ✔ | Onay bekleyen ilanlar (incele → onayla / gerekçeyle reddet) — items modülünde yapıldı | items | items |
| S-22 ✔ | Talep ve eşleşme incelemesi (Moderasyon sekmesinde "Talepler" ve "Eşleşmeler" alt sekmeleri) | claims, matches | claims-handover |
| S-23 ✔ | Teslim doğrulama / kapatma (Moderasyon sekmesinde "Teslimler") | handovers | claims-handover |
| S-24 | Şikayet kuyruğu | reports, items | moderation |

### Yönetici (`admin`)
| # | Ekran | Veri | Modül |
|---|---|---|---|
| S-25 | Kullanıcı yönetimi (liste, ara, rol ata, engelle) | users | admin |
| S-26 | Tanım yönetimi (kategori, ilçe, mahalle; **3 sekme**, silme yok, pasifleştirme, varsayılan veri yükleme) | categories, districts, neighborhoods | reference-data ✔ |
| S-26b | Yönetim ana ekranı (admin sekmesi; Tanımlar, Kullanıcılar, İşlem günlüğü, Ayarlar, Roller, Raporlar) | — | reference-data ✔ |
| S-27 | Rol-yetki yönetimi | role_permissions | admin |
| S-28 ✔ | İstatistik ve raporlar (özet sayılar, çözülme oranı, durum/ilçe/kategori dağılımı) | items | reports-statistics |
| S-29 ✔ | İşlem günlüğü (yönetim ve moderatör işlemleri; filtreli, salt okunur) | audit_logs | admin |
| S-30 | Uygulama ayarları | app_settings | admin |
| S-31 | KVKK aydınlatma metni (kayıt ve profilden) | — | herkes |

> S-03 (giriş içindeki akış) ve S-04 küçük ekranlar bağımsız sayılmasa bile **28 ekran** kalır; hedef (15) rahatça aşılır. Kapsamı daraltmak gerekirse çıkarma sırası: S-30, S-12, S-13, S-17/S-18 (K-2), S-28.

## 4. Ana akışlar
1. **Kayıp ilanı:** S-06 → "＋ İlan Ver" → S-10 (Kayıp) → gönder → `pending` → moderatör S-21 onaylar → bildirim S-08 → ilan S-06'da görünür → S-13'te eşleşme önerisi.
2. **Bulunan eşya ve teslim:** S-10 (Buldum) → onay → sahibi S-07'de "Bu benim" → S-14 kanıt → bulan S-15'te inceler → moderatör S-22 onaylar → S-16 teslim planı → iki taraf onayı → S-23 moderatör kapatır → ilan `returned`.
3. **Şikayet:** S-07 "Şikayet et" → `reports` → eşik aşılırsa ilan `under_review` → S-24.
4. **Rol atama:** S-25 → kullanıcı seç → rol değiştir (onay penceresi) → `audit_logs` kaydı.

## 5. Bileşen kütüphanesi (ortak widget'lar)
Mevcut: `ErrorBanner`, `PasswordStrengthMeter`, `EmptyState`, `ItemCard`, `StatusChip`, `RoleGuard`, **`ActionTile`, `ActionCard`, `ActionGrid`, `IconBadge`, `SectionHeader`, `FadeSlideIn`, `FloatingNavBar`, `BrandBackground`** (görsel tasarım sistemi, `prompts/visual-design.md` §4). Planlı: `PhotoPicker`, `VoiceRecorderButton` (basılı tut, sola kaydır iptal), `VoiceMessageBubble` (oynat/durdur, ilerleme), `MessageBubble`, `ErrorState` (yeniden dene), `LoadingList` (iskelet), `ConfirmDialog`, `ItemCard`, `FilterSheet`, `RoleGuard` (alt ağacı role göre gizler), `SectionHeader`.

## 6. Durum rozetleri
| Durum | Etiket | Renk rolü |
|---|---|---|
| pending | Onay bekliyor | uyarı (turuncu, `tertiaryContainer`) |
| active | Yayında | birincil (teal) |
| matched | Eşleşti | bilgi (mavi) |
| returned | Teslim edildi | başarı (yeşil) |
| closed / expired | Kapandı / Süresi doldu | nötr (gri) |
| rejected / removed | Reddedildi / Kaldırıldı | hata (kırmızı) |
| under_review | İncelemede | uyarı (turuncu, `tertiaryContainer`) |

## 7. Erişilebilirlik ve test
- Tüm ikon butonlarında `tooltip`/`Semantics`; renk dışında ikinci gösterge (metin/ikon).
- Her ekran için widget testi: **dört durum** + rol görünürlüğü. Rol koruyucusu için ayrı testler.

## 8. Açık kararlar
| No | Soru | Önerim |
|---|---|---|
| U-1 | Alt sekme sayısı rol başına 5'i geçmesin; Moderatör/Yönetici "İlan Ver"i Profil'den mi açsın? | Evet, yukarıdaki gibi |
| U-2 | Uygulama görünen adı | **Karar: "Bulan Var"** |

### Ek ekranlar (2026-12-31)
S-32 Hesabımı sil · S-33 Kayıtlı aramalar · S-34 Harita.

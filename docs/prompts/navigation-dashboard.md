# PROMPT 04 – Rol Bazlı Gezinti, Ana Sayfa ve Engellenmiş Hesap  ·  Sürüm 1

> Üretim sırası: bu prompt → kod → test → "Süreç kaydı" güncellemesi. Modül özeti: `docs/modules/navigation-dashboard.md`.
> Önceki promptlar: `authentication.md`, `login-screen.md`, `register-screen.md`.

## 1. Rol ve bağlam (yapay zekâya verilen talimat)
Sen kıdemli bir Flutter geliştiricisisin. **Bulan Var** (Malatya kayıp eşya takip) uygulamasının giriş sonrası kabuğunu yazıyorsun. Durum yönetimi `provider`, tema `lib/core/app_theme.dart`, metinler Türkçe. Ekranlar Firestore'a doğrudan erişmez. Bu modülde yeni Firestore sorgusu **yoktur**. Önce bu şartnameyi, sonra kodu, sonra testleri yaz; bulduğun hataları süreç kaydına dürüstçe yaz.

## 2. Amaç, kapsam, kapsam dışı
Amaç: giriş yapan kullanıcıya rolüne uygun gezinme ve ana sayfa sunmak. Kapsam ve kapsam dışı: modül dokümanı §1. Bu prompt **yeni paket eklemez**.

## 3. Veri modelleri
**`AppUser`** (mevcut) → ekle: `final bool isBlocked;` (`fromMap`: `map['isBlocked'] == true`, alan yoksa/yanlış tipse `false`). `toMap` yoksa eklenmez (yazma bu modülde yok).

**`AppDestination`** (yeni, `lib/core/role_access.dart`): sekme tanımı.
| Alan | Tip | Anlam |
|---|---|---|
| `id` | `AppTab` enum | `home, items, create, notifications, profile, moderation, admin` |
| `label` | String | Türkçe etiket |
| `icon`, `selectedIcon` | IconData | Material ikonları (aşağıda) |

**`RoleAccess`** (yeni): `static List<AppDestination> tabsFor(UserRole role)` – §4'teki tabloyu döndürür; **tek doğruluk kaynağı**. `abstract class RoleAccessSource { List<AppDestination> tabsFor(UserRole r); }` arayüzü ve `StaticRoleAccess` varsayılan uygulaması olsun; ileride `FirestoreRoleAccess` ile değiştirilecek (ADR A-9). Provider/kabuk bu arayüzü alır (test için enjekte edilebilir).

İkonlar: home `Icons.home_outlined/Icons.home`, items `Icons.search/Icons.search`, create `Icons.add_circle_outline/Icons.add_circle`, notifications `Icons.notifications_outlined/Icons.notifications`, profile `Icons.person_outline/Icons.person`, moderation `Icons.fact_check_outlined/Icons.fact_check`, admin `Icons.admin_panel_settings_outlined/Icons.admin_panel_settings`.

## 4. Rol → sekme (sıra önemlidir)
| Rol | Sekmeler |
|---|---|
| user | home, items, create, notifications, profile |
| viewer | home, items, profile |
| moderator | home, items, moderation, notifications, profile |
| admin | home, items, admin, notifications, profile |
Etiketler: Ana Sayfa · İlanlar · İlan Ver · Bildirimler · Profil · Moderasyon · Yönetim.

## 5. Ekran ve bileşen şartnamesi
### 5.1 `AuthGate` (mevcut, `main.dart`) – değişiklik
Sıra: yükleniyor → **`profile.isBlocked` ise `BlockedScreen`** → değilse `AppShell`. **(2026-12-20 değişikliği)** Oturum yoksa artık `LoginScreen` değil, **misafir** olarak aynı `AppShell` açılır (`viewer` sekmeleri); ayrıntı `guest-access.md` §4.

### 5.2 `AppShell` (`lib/screens/shell/app_shell.dart`)
- `Scaffold` + gövde `IndexedStack` (her sekme bir sayfa). Alt çubuk **yüzen** bir `_FloatingNavBar` (özel, aynı dosyada, dışa açık değil) içinde Material 3 `NavigationBar`'dır (bkz. §5.2.1).
- Sekmeleri `RoleAccessSource.tabsFor(profile.role)` ile kurar; seçili **sekme kimliği** (`AppTab`) state'te tutulur; rol değişince seçili sekme yeni listede **varsa korunur**, yoksa ilk sekmeye (0) dönülür.
- `NavigationBar.destinations`'ta `Semantics`/etiket; bildirim sekmesinde ileride rozet için yer (şimdilik rozet yok).
- Sayfa eşlemesi (`AppTab` → widget): `home` → `DashboardScreen`; `items`, `create`, `notifications`, `moderation`, `admin` → `ComingSoonScreen(title:, description:)`; `profile` → **geçici** `ProfileStubScreen` (ad, e-posta, rol çipi, "Çıkış yap" – mevcut `HomeScreen` içeriği buraya taşınır). Eski `HomeScreen` kaldırılır.
- Çıkış yap: onay penceresi **yok** (geri alınır işlem), `auth.signOut`.

> **Güncelleme (2026-12-20):** çubuk `lib/widgets/floating_nav_bar.dart` içindeki `FloatingNavBar`'a taşındı ve geliştirildi (cam efekti, ikon sıçraması, vurgulu "İlan Ver", dokunsal geri bildirim, yükseklik 72). Güncel şartname: `motion-navigation.md` §6. Aşağıdaki davranış kuralları geçerlidir.

#### 5.2.1 Yüzen alt gezinme çubuğu (`FloatingNavBar`)
Girdi: `selectedIndex`, `onSelected`, `tabs` (`List<AppDestination>`). Yeni paket **yok**; yalnızca tema renkleri kullanılır (sabit renk yasak).
- Yerleşim: `SafeArea(top: false, minimum: bottom 8)` içinde `Padding(left 16, top 4, right 16, bottom 8)`; çubuk ekranın dibine yapışmaz, kenarlardan içeridedir.
- Biçim: köşe yarıçapı **28** (`ClipRRect` + gölge için `DecoratedBox` aynı yarıçapla). Gölge: `scheme.shadow` %18 opaklık, `blurRadius 24`, `offset (0, 8)`.
- `NavigationBarTheme`: `height 68`, `elevation 0`, `backgroundColor: surfaceContainerHigh`, `surfaceTintColor: transparent`, `indicatorColor: primaryContainer`, `indicatorShape: StadiumBorder`.
- `NavigationBar`: `labelBehavior: alwaysShow`; her `AppDestination` için `NavigationDestination(icon, selectedIcon, label)`.
- Davranış değişmez: sekme sayısı/sırası §4'e göre rolden gelir; sekme değişimi `onSelected` ile `AppShell` state'ine bildirilir; testler `find.byType(NavigationBar)` ile çalışmaya devam eder.
- Kabul: açık ve koyu temada okunur; 360 px genişlikte 5 sekme taşmaz; metin ölçeği 2.0'da çubuk yüksekliği taşma hatası vermez.

> **Güncelleme (2026-12-20):** ana sayfa içeriği `home-redesign.md` ile genişledi (rol→kart tablosu ve davranış aynı).

### 5.3 `DashboardScreen` (S-05)
- `AppBar` başlığı "Bulan Var". Gövde `ListView` (kaydırılabilir, yatay `AppSpacing.screenPadding`, içerik genişliği `contentMaxWidth` ile ortalanmış).
- Üst: karşılama kartı – "Merhaba, {ilk ad}" + rol hapı (`UserRole.label`); **görünüm** (gradyan, slogan, süs ikonu) `prompts/visual-design.md` §5.1'de tanımlıdır.
- Altı: **rol bazlı eylem kartları**, iki sütunlu `ActionGrid` içinde `ActionCard` (şimdilik dokunulabilir ama ilgili sekmeye geçirir ya da "yakında" gösterir):
  - user: "Kayıp ilanı ver", "Bulunan eşya ilanı ver", "Taleplerim" (yakında).
  - viewer: "İlanlara göz at" (İlanlar sekmesine geçer).
  - moderator: "Onay bekleyen ilanlar", "Talepler", "Şikayetler" (yakında).
  - admin: "Kullanıcılar", "Tanımlar", "Raporlar" (yakında).
- Sayı rozetleri **yok** (veri modülleri gelince eklenecek; kodda `// TODO(items-module)` yerine dokümana yaz, kodda yorum bırakma).
- Dört durum kuralı bu ekranda geçerli değildir (yerel veri); ancak profil `null` ise `EmptyState` göster.

### 5.4 `BlockedScreen` (S-04)
Ortada kilit ikonu, başlık "Hesabınız engellendi", metin "Bu hesapla işlem yapamazsınız. Bir yanlışlık olduğunu düşünüyorsanız yönetici ile iletişime geçin.", tek buton "Çıkış yap". Geri tuşu uygulamadan çıkarır (gezinme yığını yok).

### 5.5 Ortak bileşenler (`lib/widgets/`)
- `EmptyState({icon, title, message, action?})`: ortalanmış, `Semantics` ile.
- `ComingSoonScreen({title, description})`: `EmptyState` + "Bu bölüm bir sonraki sürümde eklenecek." (kullanıcıya gösterilen geçici metin; modül gelince değişir).
- `RoleGuard({allowed: Set<UserRole>, child, fallback})`: aktif rol `allowed` içinde değilse `fallback` (varsayılan: `EmptyState` "Bu sayfaya erişim izniniz yok."). **Yalnız deneyim; güvenlik değildir** (sınıf belgesine yaz).

## 6. Durum ve akış
`AuthProvider.profile` (canlı akış) tek kaynak. `AppShell` `context.watch` ile dinler; rol/engel değişimi anında yansır. Yeni provider **eklenmez**.

## 7. Güvenlik
- Bu modül yetki **vermez**; sadece görünürlük. Her modül kendi verisini `firestore.rules` ile korur.
- `isBlocked` yalnız okunur; istemci bunu değiştirmeye çalışmaz. Engellenmiş kullanıcının yazması rules tarafında (admin modülü) kapatılacak; bugünkü kurallarda bu **henüz yoktur** – modül dokümanına "bilinen sınır" olarak yaz.

## 8. Erişilebilirlik
Çubuk etiketleri her zaman görünür (`labelBehavior: alwaysShow`). Dokunma hedefi ≥ 48 dp. Yazı büyütme 200%'de taşma yok. Sayfalar `Semantics(header)` başlığı taşır.

## 9. Kodlama standartları
`flutter analyze` sıfır uyarı; dosyalar: `lib/core/role_access.dart`, `lib/screens/shell/app_shell.dart`, `lib/screens/home/dashboard_screen.dart`, `lib/screens/profile/profile_stub_screen.dart`, `lib/screens/auth/blocked_screen.dart`, `lib/widgets/empty_state.dart`, `lib/widgets/coming_soon_screen.dart`, `lib/widgets/role_guard.dart`. Türkçe `///` belgeleri; sihirli sayı yok.

## 10. Test planı (hepsi Firebase'siz; `FakeAuthProvider` yeniden kullanılır, `isBlocked` ve rol ayarlanabilir)
**Birim (`role_access_test.dart`)**
- RA-1…RA-4: her rol için tam sekme sırası (id listesi eşit).
- RA-5: hiçbir rolde `create` ve `moderation`/`admin` birlikte yok; yalnız user'da `create`.
- RA-6: `viewer` listesinde `create`, `notifications`, `moderation`, `admin` yok.
**Model (`app_user_test.dart`)**
- M-1: `isBlocked` alanı yok → false. M-2: true → true. M-3: string `"true"` → false.
**Widget (`app_shell_test.dart`)**
- W-1…W-4: her rolde `NavigationBar` hedef sayısı ve etiketleri (user 5, viewer 3, moderator 5, admin 5).
- W-5: sekmeye dokununca sayfa değişir ve **önceki sekmenin durumu korunur** (profil ↔ ana sayfa).
- W-6: rol `user → viewer` değişince çubuk 3 sekmeye iner; seçili sekme (Bildirimler) yok olduysa ilk sekmeye döner. W-6b: seçili sekme (Profil) yeni rolde de varsa korunur.
- W-7: engelli profil → `BlockedScreen`, `NavigationBar` yok; W-7b: "Çıkış yap" `signOut` çağırır.
- ~~W-8~~ `AuthGate` canlı geçişi: `main.dart` içindeki `AuthGate` Firebase başlatan `main()` ile aynı dosyada olduğundan birim testi yazılmadı → cihazda elle (bkz. aşağıda).
**Widget (`dashboard_screen_test.dart`)**
- D-1: karşılama "Merhaba, {ilk ad}" (çok kelimeli adda ilk kelime). D-2: rol çipi. D-3…D-6: rolün kartları görünür, diğer rollerinkiler **görünmez**. D-7: "İlanlara göz at" kartı İlanlar sekmesine geçirir.
**Widget (`role_guard_test.dart`, `empty_state_test.dart`)**: izinli rol çocuğu gösterir; izinsiz rol varsayılan fallback; `EmptyState` eylem butonu çalışır.
**Büyük yazı:** `textScaler 2.0` ile `AppShell` ve `DashboardScreen` taşma hatası vermez (W-9, D-8).
`UserRole.viewer.label` "Misafir" idi; misafir (girişsiz) sonraya bırakıldığı için **"Görüntüleyici"** yapıldı.
**Cihazda elle (işaretsiz kalır):** [ ] 4 rolle giriş, sekmeler doğru; [ ] konsoldan `isBlocked: true` yazınca engel ekranı; [ ] rol değiştirince canlı güncellenir; [ ] koyu tema.

## 11. Kabul kriterleri
- Eski `HomeScreen` kaldırılmış, `main.dart` yeni akışı kullanıyor.
- Yukarıdaki tüm otomatik testler geçiyor, `flutter analyze` temiz, **mevcut 59 test bozulmadı**.
- Doküman `Durum` bölümü ve süreç kaydı gerçeği yansıtıyor (cihazda denenmeyenler işaretsiz).

## 12. Diğer modüllerle ilişki
Her yeni modül, kendi sekmesinin yer tutucusunu gerçek ekranla değiştirir ve gerekiyorsa `RoleAccess`'e girdi ekler. `reference-data` modülü `RoleAccessSource`'un Firestore uygulamasını getirir. Bildirim rozeti `messaging-notifications` modülünde eklenir.

## Süreç kaydı (PDD izlenebilirliği)
| Tarih | Olay |
|---|---|
| 2026-12-17 | Prompt v1 yazıldı (kullanıcı kararları K-1…K-7 sonrası). |
| 2026-12-17 | Kod yazıldı: `role_access.dart`, `AppShell`, `DashboardScreen`, `BlockedScreen`, `ProfileStubScreen`, `EmptyState`, `ComingSoonScreen`, `RoleGuard`; `AppUser.isBlocked`; eski `HomeScreen` silindi; `main.dart` `AuthGate` güncellendi. |
| 2026-12-17 | Sapmalar: (1) seçili sekme indeks yerine **kimlikle** tutuldu (rol değişince aynı sekme korunur, daha doğru davranış); (2) `AppShell`'e yalnız test amaçlı `pageBuilder` parametresi eklendi; (3) `AuthGate` birim testi yok (Firebase'e bağlı `main.dart`). |
| 2026-12-19 | Alt çubuk **yüzen** biçime alındı (`_FloatingNavBar`, §5.2.1): yuvarlak köşe 28, gölge, hap biçimli seçim göstergesi, kenar boşlukları. Davranış ve sekme tablosu değişmedi. Önce kod sonra doküman yazıldı (sıra ihlali); doküman bu kayıtla düzeltildi. `flutter analyze` temiz, tüm testler (242) geçti. Cihazda **gözle denenmedi**. |
| 2026-12-20 | **Görsel yenileme** (`prompts/visual-design.md`): ana sayfa karşılama kartı gradyanlı hero oldu, eylem kartları `ListTile` yerine iki sütunlu `ActionCard` ızgarası oldu; başlıklar, rol→kart tablosu ve davranış **değişmedi** (D-1…D-9 aynen geçti). Profil geçici ekranı avatar + hesap kartı kazandı. Cihazda **gözle denenmedi**. |
| 2026-12-17 | Test: **93 test geçti** (önceki 59 + 34 yeni), `flutter analyze` temiz. **Cihazda denenmedi.** |
| 2026-12-20 | Alt çubuk `FloatingNavBar`'a taşındı ve yeniden tasarlandı; sekme geçişine yumuşak solma eklendi (`motion-navigation.md`). Sekme tablosu ve davranış aynı, mevcut D-/N- testleri aynen geçti. Cihazda **gözle denenmedi**. |
| 2026-12-20 | Ana sayfa yeniden tasarlandı (`home-redesign.md`): hero + arama hapı, istatistik şeridi, son ilanlar, "Nasıl çalışır?". D-1…D-9 geçti; 4 testin yalnız pencere boyu büyütüldü. Cihazda **gözle denenmedi**. |
| 2026-12-20 | Misafir (oturumsuz) kabuğu alt çubuksuz ve Profil'siz; İlanlar ayrı sayfa (`guest-access.md` §4.5). Oturumlu roller ve `RoleAccess` tablosu değişmedi. |
| 2026-12-21 | `user` ana sayfa: "Kayıp ilanı ver" / "Bulunan eşya ilanı ver" kartları artık doğru türle önceden seçili form sayfası açar (`user-role.md` Adım 1). |

# PROMPT 08 – Görsel Tasarım Sistemi ve Arayüz Güzelleştirme  ·  Sürüm 1

> Üretim sırası: bu prompt → kod → test → "Süreç kaydı" güncellemesi. Üst belge: `docs/05-ui-ux-guidelines.md` §1, §5, §9.
> Bu prompt **davranışı değiştirmez**: veri, rol, doğrulama, gezinme kuralları aynı kalır. Yalnızca görünüm, boşluk, renk, tipografi ve ortak bileşenler değişir.

## 1. Rol ve bağlam (yapay zekâya verilen talimat)
Sen kıdemli bir Flutter/Material 3 tasarım mühendisisin. **Bulan Var** (Malatya kayıp eşya takip) uygulamasının mevcut arayüzü "çıplak Material" görünümünde: düz beyaz kartlar, tek tip liste satırları, çerçeveli ham girdi alanları, kimliksiz ana sayfa. Hedef: logo ile uyumlu, sıcak, modern ve tutarlı bir görünüm. Yeni paket **eklenmez**; sabit renk yalnızca `app_theme.dart` içinde tanımlanır, ekranlar renkleri **temadan** alır.

## 2. Amaç, kapsam, kapsam dışı
- **Kapsam içi:** tema (renk, tipografi, bileşen temaları), ortak bileşenler (`ActionTile`, `SectionHeader`, `AppCard` boşluk/biçim kuralı, `EmptyState`, `ItemCard`, `StatusChip`), ana sayfa (S-05), ilan listesi (S-06), profil (S-09 geçici), yönetim ana ekranı (S-26b), giriş/kayıt ekranlarının görsel cilası, alt gezinme çubuğunun tema ile uyumu.
- **Kapsam dışı:** yeni ekran, yeni özellik, animasyon paketi, özel yazı tipi dosyası, görsel (fotoğraf) yükleme, ikon seti değişikliği.

## 3. Tasarım dili
**Marka.** Logo iki renklidir: **teal (turkuaz)** büyüteç + **turuncu** konum iğnesi/anahtar. Teal = birincil, turuncu = vurgu (tertiary). Turuncu yalnızca dikkat çekilecek yerde (Kayıp etiketi, "bekliyor" rozeti, ana CTA vurgusu) kullanılır; yüzeyin büyük kısmı nötr kalır.

### 3.1 Renk (`AppTheme`)
| Rol | Açık tema | Koyu tema | Not |
|---|---|---|---|
| tohum (`seed`) | `0xFF0E8C93` | aynı | `ColorScheme.fromSeed` |
| `tertiary` | `0xFFE8710A` | `0xFFFFB77C` | turuncu vurgu |
| `tertiaryContainer` | `0xFFFFDDC2` | `0xFF5C2E00` | "bekliyor", "kayıp" zemin |
| `onTertiaryContainer` | `0xFF3A1B00` | `0xFFFFDCC2` | |
| sayfa zemini | **beyaz** (`surfaceContainerLowest`); sol üst çeyrek daire süsü §5.7 | `surface` | v2'de hafif turkuaz tonluydu |
| kart zemini | `surfaceContainerLowest` + 1 px `outlineVariant` çizgi, **gölge yok** | `surfaceContainerLow` | |
Kontrast: metin/zemin en az 4.5:1 (M3 şeması bunu sağlar; özel renk eklenmez).

### 3.2 Şekil ve boşluk (`AppSpacing` eklemeleri)
`radius` 12 (girdi, küçük) · `radiusCard` **18** · `radiusHero` **28** · `radiusChip` 10 · sayfa kenar boşluğu 16 (liste) / 24 (form) · bölüm arası 24 · kart içi 16. Dokunma hedefi ≥ 48.

### 3.3 Tipografi
Sistem yazı tipi; ağırlık ve harf aralığıyla hiyerarşi kurulur: `headlineSmall` w700, `titleLarge` w700, `titleMedium` w600, `labelLarge` w600. Gövde metni `bodyMedium` 14/20. Metin ölçeği 2.0'da taşma olmamalıdır.

### 3.4 Bileşen temaları (hepsi `AppTheme._build` içinde)
- `AppBar`: sol hizalı başlık (`centerTitle: false`), zemin = sayfa zemini, `scrolledUnderElevation: 0`. **Başlık büyütüldü (2026-12-20):** 28 sp, w800, harf aralığı −0,3; `toolbarHeight` 68. Tüm sayfalar bu temadan alır (marka başlığı ve İlanlar dahil); 2× yazı ölçeğinde `ellipsis` ile taşmaz.
- `Card`: yukarıdaki kart kuralı, köşe 18, `margin` 0 (aralık ekran tarafından verilir), `clipBehavior: antiAlias`.
- `InputDecoration`: **dolu** (`filled`), zemin `surfaceContainerLowest`, kenarlık `outlineVariant`, odakta `primary` 2 px, hata `error`; köşe 14.
- `FilledButton`: yükseklik 52, köşe 14, w600. `OutlinedButton`/`TextButton`: en az 48 yükseklik (genişlik **sonsuz değil**, `Row` içinde kullanılabilsin). `IconButton.filledTonal` varsayılan kalır.
- `TabBar`: gösterge hap biçimli, etiket w600, alt çizgi yok (`dividerColor: transparent`).
- `Chip`: köşe 10, kenarlık yok, zemin `secondaryContainer`.
- `SnackBar`: `floating`, köşe 14. `Dialog`: köşe 24. `BottomSheet`: üst köşe 28, tutamaç görünür.
- `NavigationBar` (yüzen çubuk, `navigation-dashboard` §5.2.1) tema ile uyumlu kalır; seçili ikon `onPrimaryContainer`.

## 4. Ortak bileşenler (`lib/widgets/`)
- **`SectionHeader({title, trailing?})`** – bölüm başlığı: `titleMedium` w700, altında boşluk 8, `Semantics(header: true)`.
- **`ActionTile({icon, title, subtitle?, onTap, tone})`** – kart içinde: solda 44×44 yuvarlatılmış kare **renkli ikon kutusu** (`ActionTone.primary|accent|neutral` → `primaryContainer|tertiaryContainer|secondaryContainer`), ortada başlık (+ alt başlık), sağda `chevron_right`. Tüm kart dokunulabilir (`InkWell`, dalga şekli kart köşesine uyar). `Semantics(button: true)`.
- **`ActionCard({icon, title, onTap, tone})`** – ana sayfa ızgarası için dikey kart: üstte ikon kutusu, altta başlık (en çok 2 satır). İki sütunlu ızgarada **satırlar eşit yükseklikte** olur (`IntrinsicHeight`), `GridView` kullanılmaz (metin ölçeğinde taşmasın).
- **`EmptyState`**: ikon, 96 px yuvarlak `primaryContainer` %60 zemin içinde 44 px; başlık `titleLarge`; ileti `onSurfaceVariant`.
- **`ItemCard`**: solda 48×48 kategori ikon kutusu (kayıp ilanında `tertiaryContainer`, bulunanda `primaryContainer`); başlık w600; ikinci satır `konum ikonu + ilçe · tarih`; açıklama tek satır; üstte küçük **tür etiketi** ("Kayıp"/"Bulunan", ikon + metin); `showStatus` ise `StatusChip` altta; sağda `chevron_right`. Tüm karta dokunulur.
- **`StatusChip`**: köşe 10, dolgu aynı, yazı 12 w600, ikon 14. Renk eşlemesi `05` §6 ile aynı.

## 5. Ekran şartnameleri
> **Güncelleme (2026-12-20):** ana sayfa bu bölümdeki yapıdan genişletildi (arama hapı, istatistik şeridi, son ilanlar, nasıl çalışır; misafir daveti AppBar kapsülünde): güncel şartname `home-redesign.md`.

> **Güncelleme (2026-12-20):** İlanlar sayfası ve ortak `ItemCard` görünümü `items-redesign.md` ile yenilendi.

### 5.1 Ana sayfa (S-05) – `DashboardScreen`
- `AppBar`: başlık "Bulan Var" (marka), sağda hiçbir şey yok.
- **Karşılama kartı** (`hero`): köşe 28, `primary` renginden, üzerine `shadow` %35 karıştırılarak koyulaşan **doğrusal gradyan** (sol-üst → sağ-alt); yazı `onPrimary` (kontrast için koyulaşma yönü seçildi). İçerik: "Merhaba, {ilk ad}" (`headlineSmall` w700), slogan satırı ("Kaybolanlar bulunsun, bulunanlar sahibine ulaşsın."), altında rol hapı (yarı saydam `onPrimary` zemin, `Text(rol.label)`), sağ altta soluk büyük `travel_explore` ikonu (süs; `ExcludeSemantics`).
- Altında `SectionHeader("Neler yapmak istersin?")` (user/viewer) ya da "Hızlı erişim" (moderator/admin).
- Kartlar **2 sütunlu ızgara** (`ActionCard`). Genişlik `contentMaxWidth` ile sınırlı ve ortalı; çift sayıda değilse son satırda boş yarım bırakılır.
- Ton: "Kayıp ilanı ver" `accent`, "Bulunan eşya ilanı ver" `primary`, moderasyon/yönetim kartları `primary`, ortak kartlar (İlanlarım, Taleplerim, Eşleşme önerilerim, Teslim noktaları) `neutral`.
- Davranış, başlıklar ve rol→kart tablosu **değişmez** (mevcut testler aynen geçmeli).

### 5.2 İlanlar (S-06) – `ItemsScreen`
Arama alanı: dolu, hap biçimli (köşe 28); mevcut `labelText: 'Ara'` korunur (test ve erişilebilirlik). Sekmeler `AppBar.bottom` içinde yatay 16 boşlukla durur. Filtre düğmesi `IconButton.filledTonal` (rozetli) kalır. Sekmeler hap göstergeli `TabBar`. Liste aralığı 10, yeni `ItemCard`.

### 5.3 Profil (S-09, geçici) – `ProfileStubScreen`
Ortalanmış büyük **harf avatarı** (72 px daire, `primaryContainer`, adın baş harfi), ad `titleLarge`, e-posta `onSurfaceVariant`, rol hapı; altında "Hesap" kartı (rol, e-posta satırları ikonlu) ve tam genişlik `OutlinedButton.icon` "Çıkış yap". Davranış aynı (`auth.signOut`, onay yok).

### 5.4 Yönetim ana ekranı (S-26b) – `AdminHubScreen`
Satırlar `ActionTile` olur. "Hazır" kartlar (Tanımlar, Onay bekleyen ilanlar) üstte **başlıksız** (AppBar başlığı "Yönetim" ile çakışmaması için), "yakında" kartları altta `SectionHeader("Yakında")` ve `neutral` ton. Metinler değişmez.

### 5.5 Giriş / Kayıt
Logo yüksekliği 120 kalır; başlık w700; form alanları yeni `InputDecoration` temasını otomatik alır. Davranış, metin ve doğrulama değişmez. **Giriş ve Kayıt §5.7'deki marka arka planını kullanır.**

### 5.7 Marka arka planı (tüm sayfalar)
**Tüm ekranlar** (açılış S-00, giriş S-01 ve uygulama içindeki bütün sayfalar) aynı zemini paylaşır; tutarlılık tek yerden gelir: `lib/widgets/brand_scaffold.dart` (`BrandBackground`, `BrandCorner`, `BrandScaffold`).
- Zemin **beyaz** (`surfaceContainerLowest`). **Uygulama sistem temasından bağımsız olarak her zaman açık temadadır** (`themeMode: ThemeMode.light`); koyu tema kodu (`AppTheme.dark()`) yedekte durur, kullanıcıya sunulmaz.
- **Sol üst köşede TEK renkli, yumuşak kenarlı çeyrek daire süsü:** köşede merkezli `RadialGradient`; tek renk `primary` (teal), yalnızca saydamlığı değişir: merkez %26 → %60 yarıçapta %10 → kenarda %0 (`stops 0 / 0.6 / 1`). **Sert kenar ve gölge yoktur**; daire kenarına doğru beyaza eriyerek kaybolur (profesyonel, "kesik" görünmez). Yarıçap = `min(ekran genişliği × 0.6, 260)`. Süs içeriğin **arkasında**, `IgnorePointer` + `ExcludeSemantics`.
- **Uygulama içi sayfalara uygulanışı:** `AppTheme` içinde `scaffoldBackgroundColor` ve `AppBar.backgroundColor` **şeffaf**; her sayfa rotası `BrandPageTransitionsBuilder` ile sarılır: geçiş animasyonu (Android Zoom / iOS Cupertino) aynen korunur, ama sayfa içeriği opak `BrandBackground` (zemin + süs) üstüne çizilir. Böylece sayfa geçişlerinde alttaki sayfa görünmez, her sayfada süs vardır. Kartlar ve girdiler kendi zeminlerini taşır (beyaz üstünde ince çizgili).
- `BrandScaffold` (açılış/giriş): içeriği ayrıca `Theme(AppTheme.light())` ile sarar, yani bu iki ekran sistem koyu temasında da açık görünür; uygulama içi sayfalar da artık sabit açık temadadır (aşağıdaki karar).
- Kayıt ekranı da rota olduğu için süsü otomatik alır. Renkler yalnız temadan gelir (yeni sabit renk yok).

### 5.8 Giriş, kayıt ve engellendi: ortak düzen (2026-12-24; §5.5'in yerini alır)
- **`AuthShell`:** beyaz marka zemini (§5.7); gölgeli yuvarlak zeminde logo, büyük birincil renkli başlık, alt başlık; form yumuşak gölgeli kartta; ikincil eylemler kartın altında; parçalar sırayla gelir.
- **Giriş:** "Şifremi unuttum" şifre alanının altında sağda; "Hesabın yok mu? Kayıt ol" çerçeveli düğme.
- **Kayıt:** artık aynı zemin ve logo; üst çubuk yerine sol üstte geri düğmesi (kayıt sürerken çalışmaz).
- **Engellendi:** logo yerine kilit simgesi, başlık, açıklama, "Çıkış yap".
- **Değişmeyen:** doğrulama, kilitleme, odak, otomatik doldurma ve mevcut metinler. Yeni tek metin: "Hesabın yönetici tarafından durduruldu."

### 5.9 Tanımlar ve teslim noktası formu (2026-12-24)
- **Tanımlar:** her sekmede "N kayıt · M aktif" özeti; kayıtlar kart: ikon rozeti, ad, alt bilgi, "Pasif" etiketi (pasif rozet soluk), aktiflik anahtarı, düzenle. Kartlar sırayla gelir.
- **Teslim noktası formu:** alanlar "Nokta", "Konum", "İletişim ve durum" bölüm kartlarında.
- Davranış, doğrulama ve diyaloglar değişmez.

### 5.10 Ortak görünüm yenilemesi (2026-12-26)
- **Kartlar:** yumuşak teal gölge (`elevation` 2), daha açık kenar çizgisi.
- **Bölüm başlığı:** solda teal→turuncu dikey vurgu çizgisi.
- **Boş durum:** iç içe iki halka içinde teal geçişli dolgu daire.
- **İkon kutusu ve ana sayfa eylem kartları:** ton rengiyle hafif geçiş.
- **Profil:** menü satırlarında renkli ikon kutuları. **Yönetim:** "İçerik" ve "Sistem" bölümleri.
- **Raporlar:** renkli sayaçlar, çözülme oranı halkası, yuvarlak uçlu çubuklar.
- Alt çubuk: `motion-navigation.md` §6.

## 6. Erişilebilirlik
Renk tek başına bilgi taşımaz (tür etiketi ve durum rozeti ikon + metin içerir). Tüm dokunulabilir kartlar `Semantics(button: true)` ve ≥ 48 dp. Süs ikonları `ExcludeSemantics`. Açık ve koyu temada kontrast korunur. Metin ölçeği 2.0'da taşma hatası yok.

## 7. Test planı
Mevcut testler geçmelidir (davranış değişmedi; tek istisna: `H-1` testi, kartlar uzadığı için pencere boyunu büyütür). Eklenecek testler (`test/visual_widgets_test.dart`):
1. `ActionTile`: başlık görünür, dokununca `onTap` çağrılır, `Semantics` düğmedir.
2. `ActionCard` ızgarası: tek sayıda kartta taşma yok; metin ölçeği 2.0'da taşma yok.
3. `SectionHeader`: başlık görünür ve `header` anlamı var.
4. `ItemCard`: kayıp ilanında "Kayıp" etiketi, bulunanda "Bulunan" etiketi; `showStatus` ile rozet.
5. `AppTheme`: açık ve koyu şema üretir; `FilledButton` ve `Card` teması şartnamedeki köşe yarıçaplarını taşır; `tertiary` turuncu aileden.
6. `EmptyState`: eylem düğmesi dokunulabilir.
7. Profil: avatar baş harfi, çıkış düğmesi `signOut` çağırır.

## 8. Kabul kriterleri
- `flutter analyze` temiz; tüm testler (mevcut + yeni) geçiyor.
- Ekranlarda sabit renk (`Color(0x…)`, `Colors.x`) **yalnız** `app_theme.dart` içinde.
- Doküman `05` §1 ve §5 ile modül belgeleri bu şartnameyi yansıtıyor.
- Cihazda/simülatörde gözle denenmediyse süreç kaydında **açıkça** "gözle denenmedi" yazar.

## Süreç kaydı (PDD izlenebilirliği)
| Tarih | Olay |
|---|---|
| 2026-12-20 | Prompt v1 yazıldı (kullanıcı isteği: "arayüz çok kötü duruyor, güzelleştir; PDD'yi güncellemeyi unutma"). Kod bu şartnameden sonra yazıldı. |
| 2026-12-20 | Kod: `AppTheme` (marka renkleri, bileşen temaları), yeni `ActionTile`/`ActionCard`/`ActionGrid`/`IconBadge`/`SectionHeader`; `EmptyState`, `ItemCard` (tür etiketi, ikon kutusu), `StatusChip`, `DashboardScreen` (gradyan karşılama + 2 sütun ızgara), `ItemsScreen` (hap arama, hap sekme), `ProfileStubScreen` (avatar + hesap kartı), `AdminHubScreen` (`ActionTile`). |
| 2026-12-20 | Sapmalar: (1) Yönetim ekranındaki "Yönetim" bölüm başlığı AppBar ile çakıştığı için **kaldırıldı**; (2) `H-1` testi yalnız pencere boyu büyütülerek güncellendi (davranış aynı); (3) ana sayfa kartlarına slogan satırı eklendi. |
| 2026-12-20 | Hata/ders: kodu biçimlendirirken `dart format lib` **tüm kod tabanını** yeniden biçimlendirdi (istenmeyen gürültü). Yalnızca değiştirilen dosyalar biçimlendirilmeli; dokunulmayan dosyalardaki biçim gürültüsü geri alınmalıdır. |
| 2026-12-20 | **Marka arka planı (§5.7):** kullanıcı isteği — açılış ve giriş ekranlarında beyaz zemin + sol üstte çeyrek daire süsü, iki ekranda tutarlı. `BrandScaffold` eklendi; `SplashScreen` ve `LoginScreen` buna taşındı. Giriş ekranı artık sistem koyu temasında da açık tema ile çizilir (bilinçli sapma). Kayıt ekranı kapsam dışı bırakıldı. |
| 2026-12-20 | Test: `test/visual_widgets_test.dart` (V-1…V-8, 10 test) eklendi. Tüm testler geçti (**370**: önceki 360 + 10 yeni), `flutter analyze` yeni sorun üretmedi. **Cihazda/simülatörde gözle denenmedi** (Firebase girişi gerektirir); yalnızca widget testleriyle doğrulandı. |

| 2026-12-20 | Test: `test/brand_scaffold_test.dart` (BS-1…BS-3) eklendi; tüm testler geçti (381), analiz yeni sorun üretmedi. **Cihazda gözle denenmedi.** |
| 2026-12-20 | **Düzeltme (kullanıcı geri bildirimi: "uygulamanın sayfalarında görünmüyor ve tek renk olsun"):** süs yalnız açılış/girişte vardı; şimdi **her sayfada** (şeffaf scaffold + `BrandPageTransitionsBuilder`) ve **tek renk** (`primaryContainer`). Sayfa zemini tüm uygulamada beyaz oldu (önceden hafif turkuaz). §5.7 baştan yazıldı. |
| 2026-12-20 | Test: `brand_scaffold_test.dart` güncellendi (BS-1 tek çeyrek daire, BS-4 uygulama içi rota zemini/süsü). Tüm testler geçti, analiz yeni sorun üretmedi. Sapma: sayfa zemini artık şeffaf `Scaffold` + rota sarmalayıcıdır; `AppTheme` `brand_scaffold.dart`'a bağımlı oldu. **Cihazda gözle denenmedi** (özellikle iOS geri kaydırma ve sekme geçişleri). |
| 2026-12-20 | **Ayar (ekran görüntüsü geri bildirimi):** çeyrek daire büyütüldü (0.45→0.6, 180→260 px) ve bulanık gölge eklendi. Kullanıcı "sağ üst" dedi, görüntüde süs sol üstteydi; konum **değiştirilmedi**. Yalnız `BrandCorner` değişti. |
| 2026-12-20 | **Düzeltme (ekran görüntüsü: telefon koyu temadayken sayfalar siyah):** `themeMode` `system` → `light`. Gerekçe: kullanıcı "sayfa beyaz olsun" dedi; sistem koyu temasını izlemek bu kararla çelişiyordu. Koyu tema artık sunulmuyor (kod yedekte). |
| 2026-12-20 | **Yumuşatma (kullanıcı: "renk çok kesik, profesyonel yap"):** düz dolgu + sert gölge yerine `primary` tonunda radyal gradyan (merkezden kenara %26→%0). Önceki "gölgeli blurlu" isteği, kenarın eriyerek bulanık görünmesiyle karşılandı; ayrı `BoxShadow` kaldırıldı. |
| 2026-12-20 | Ana sayfa `home-redesign.md` ile yeniden tasarlandı (§5.1 genişledi). |
| 2026-12-20 | İlanlar sayfası + `ItemCard` `items-redesign.md` ile yeniden tasarlandı (canlı tür renkleri, hap sekme, filtre çipleri). |
| 2026-12-20 | AppBar başlığı 28 sp / w800, `toolbarHeight` 68 (tüm sayfalar). "Aramıza katıl" alt sayfası logolu yeniden tasarlandı (`home-redesign.md` §2.1). |
| 2026-12-20 | Teslim noktaları sayfası `dropoff-redesign.md` ile yeniden tasarlandı. |
| 2026-12-24 | **Kimlik ekranları (kullanıcı: "Giriş ve kayıttan başla"):** §5.8, ortak `AuthShell`; tüm testler 620 geçti, **cihazda gözle denenmedi**. |
| 2026-12-24 | **Tanımlar (kullanıcı: "Tanımlar ekranına geç"):** §5.9; tüm testler 620 geçti, **cihazda gözle denenmedi**. |
| 2026-12-24 | **Simulatörde bulunan hatalar:** durum çubuğu (saat, pil) beyaz zeminde beyazdı → koyu yapıldı. Cihazdaki uygulama adı ilk şablondan kalma "Abone Cep"/"abone_cep" idi → "Bulan Var" (K-7). Giriş ve kayıt iPhone 17 simulatöründe görüldü. |
| 2026-12-24 | **Görünüm düzeltmeleri (kullanıcı: "Önce görünümü düzelt"):** "İlanlar" başlığı diğer sayfalarla aynı renk; arama alanına ince çerçeve; profilde ad/e-posta tekrarı kaldırıldı ("Hesap" yalnız ilçe/telefon varsa). 620 test geçti; İlanlar ve Profil iPhone 17 simulatöründe görüldü. |
| 2026-12-26 | **Görünüm yenilemesi (kullanıcı: "sayfaları güzelleştir, bottom appbar çok şık olsun, tasarımı baştan sona incele, PDD güncelle"):** §5.10 ve `motion-navigation.md` §6 v2. 663 test geçti, analiz temiz. Misafir ana sayfası emülatörlü simülatörde, alt çubuk ve Yönetim ekranı test ortamında görüntü alınarak görüldü; giriş yapılmış diğer ekranlar gözle denenmedi. |

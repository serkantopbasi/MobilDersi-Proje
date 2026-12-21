# PROMPT 12 – Ana Sayfa Yeniden Tasarımı (Profesyonel Görünüm)  ·  Sürüm 1

> Üretim sırası: bu prompt → kod → test → "Süreç kaydı". Üst belgeler: `visual-design.md` §5.1 (bu belge onu **geliştirir**), `motion-navigation.md`, `guest-access.md`, `navigation-dashboard.md` §5.3.
> Davranış (rol→kart eşlemesi, kart başlıkları, gezinme) **değişmez**; yeni içerik bölümleri eklenir. Mevcut D-1…D-9 testleri aynen geçmelidir.

## 1. Gerekçe (ekran görüntüsünden gözlemler)
Misafir ana sayfa: ekranın alt yarısı **boş**; karşılama kartı düz; davet kartı sıradan bir çerçeve; iki kart "ilanlara göz at"/"teslim noktaları" dışında içerik yok; ilan akışı görünmüyor. Hedef: dolu, canlı, güven veren, hiçbir bölümün "sıradan" durmadığı bir vitrin.

## 2. Sayfa yapısı (yukarıdan aşağı, `ListView`, genişlik `contentMaxWidth`)
| # | Bölüm | Kim görür | Not |
|---|---|---|---|
| 0 | **Üst çubuk** | herkes | Solda küçük marka logosu (28 px) + "Bulan Var" (w800, birincil renk). Tek `Bulan Var` metni. |
| 1 | **Hero** | herkes | Gradyan (teal → koyu teal), **dekoratif yarı saydam daireler**, büyük selam ("Merhaba, {ad}" / misafirde "Hoş geldin"), slogan, **rol hapı** (misafirde "Misafir"). İçinde alta gömülü **arama hapı** (beyaz, "Kayıp ya da bulunan eşya ara…"); dokununca **İlanlar** sekmesine geçer. |
| 2 | **İstatistik şeridi** | herkes | 3 mini kart: **Yayında** (toplam), **Kayıp**, **Bulunan**; değerler gerçek `ItemsProvider` verisidir; **sayaç animasyonu** (0→değer, 700 ms). Yüklenirken "–". |
| 3 | ~~Davet bandı~~ | — | Kaldırıldı; davet AppBar'da yazı + ikon olarak (§2.1). |
| 4 | **Hızlı işlemler** | herkes | Mevcut iki sütunlu `ActionCard` ızgarası (rol kümesi aynı). Başlık: staff için "Hızlı erişim", diğerleri "Neler yapmak istersin?" (**değişmez**). |
| 5 | **Son ilanlar** | herkes | Başlık + sağda "Tümünü gör" (İlanlar sekmesi). En yeni **3** yayındaki ilan `ItemCard` ile. Yüklenirken **iskelet kartlar**; boşsa açıklayıcı boş kart ("Henüz yayında ilan yok."); hata varsa ince hata bandı. |
| 6 | **Nasıl çalışır?** | staff dışındakiler | 3 adım: **Bildir** → **Eşleş** → **Teslim et** (numaralı daire + bağlayıcı çizgi, ikon, kısa metin). |

### 2.1 Animasyonlu davet ("Aramıza katıl" yazısı + ikon) — *2026-12-20, ikinci sürüm*
**Yalnız misafir.** Ana sayfa gövdesinde davet **bandı yoktur**; davet yalnız AppBar'dadır.
- **AppBar sağında ikon** (`Icons.person_add_alt_1`, tooltip "Giriş yap veya kayıt ol"). Dokununca alt sayfa açılır: "Aramıza katıl", metin, **Giriş yap** (dolu) ve **Kayıt ol** (çerçeveli); düğmeye basınca sayfa kapanır, ilgili ekran açılır.
- **Kapsül (üçüncü sürüm):** yazı ve ikon **tek bitişik kapsüldür** (araya boşluk yok, tek `StadiumBorder` zemin). Renkler **tek aileden**: zemin `primaryContainer`, yazı ve ikon `onPrimaryContainer` (turuncu/ikinci renk **kullanılmaz**, rozet noktası yok).
- **Zaman çizelgesi** (tek `AnimationController`, 3,6 sn, zamanlayıcı yok): 0–0,4 sn kapsül ikonun solundan **sağa doğru kayarak** belirir → ~2,3 sn okunur → 0,8 sn boyunca yazı **ikona doğru sağa kayar, solar ve genişliği 0'a iner** (kapsül yalnız ikon çemberine daralır). Yazıya ya da ikona dokunmak alt sayfayı açar.
- **Renk geçişi:** yazı kaybolurken tüm kapsülün zemini `primaryContainer` → `primary`, ikon `onPrimaryContainer` → `onPrimary` akıcı geçer; aynı anda ikon bir kez nabız atar (1 → 1,2 → 1). Son renk kalıcıdır.
- Sekme değiştirip dönmek animasyonu **yeniden başlatmaz** (`IndexedStack` durumu korur).
- **Hareket azaltma açıksa:** animasyon yok; yazı statik görünür, ikon kapsül renginde kalır.
- Oturum açılınca yazı ve ikon kalkar. Profil ve ilan detayındaki `GuestPrompt` kalıcıdır, animasyonsuzdur.
- **Alt sayfa ("Aramıza katıl") tasarımı — 2026-12-20:** sürükleme tutacağı, ortada **uygulama logosu** (`assets/logo/logo.png`, 72 px, yumuşak teal daire hâle içinde), "Aramıza katıl" (başlık, w800), "Bulan Var ile kaybolanları bulunanlara ulaştır." alt metni; **üç avantaj satırı** (ikon rozetli): *İlan ver* — kayıp ya da bulduğun eşyayı paylaş; *Talep et* — eşyanı sahiplenip teslim al; *Bildirim al* — eşleşme ve durum haberleri; ardından **Giriş yap** (dolu, ≥ 52 yükseklik) ve **Kayıt ol** (çerçeveli), en altta küçük "Şimdilik göz atmaya devam et" metin düğmesi (sayfayı kapatır). Sayfa `isScrollControlled` + `SafeArea`; yüksek yazı ölçeğinde kaydırılır. Üst köşeler 28 yarıçaplı; açılışta alttan yükselir (varsayılan). Düğme metinleri ve davranışı aynı.
- Önceki sürümdeki gövde bandı ve ikona uçan kopya **kaldırıldı** (kullanıcı istemedi).

Staff (moderator/admin) için bölüm 6 gösterilmez; bölüm 2 ve 5 gösterilir.

## 3. Bileşenler (`lib/screens/home/home_sections.dart`)
- `HomeHero({firstName, roleLabel, guest, onSearch})`
- `HomeStats({total, lost, found, loading})` — `_CountUp` (`TweenAnimationBuilder<int>`), hareket azaltmada anında değer.
- `HowItWorks()` ve `RecentItemsSection({onSeeAll, onOpenItem})`, `_SkeletonCard` (**sonsuz animasyon yok**; statik gri kutular + tek seferlik solma, testlerde `pumpAndSettle` takılmasın).
- `GuestPrompt` (mevcut) başlık/ikonla yenilenir; profil ve ilan detayındaki kullanımları bozulmaz.

## 4. Veri
`ItemsProvider`'a eklenir: `int get activeCount`, `int countOf(ItemType)`, `List<Item> recent([int n = 3])` (yayındaki ve süresi dolmamış ilanlar, `createdAt` azalan; `createdAt` yoksa sona). Yeni sorgu **yok**; misafir akışı da bu veriyi taşır. Kategori ikonu `ReferenceProvider.categoryIconKey`.

## 5. Görsel kurallar
Renkler yalnız temadan. Hero: köşe 28; dekoratif daireler `onPrimary` %8–12 opaklık. Arama hapı: beyaz (`surfaceContainerLowest`), köşe 28, gölge yumuşak; en az 52 yükseklik; `Semantics(button: true, label: 'Eşya ara')`. İstatistik kartı: `Card`, ikon kutusu (`IconBadge` 36), değer `titleLarge` w800, etiket `labelSmall` (tek satır, taşarsa …). Adım göstergesi: 32 px daire (`primary` zemin, `onPrimary` rakam) + dikey bağlayıcı çizgi (`outlineVariant`). Tüm bloklar `FadeSlideIn.staggered` ile sırayla gelir.

## 6. Erişilebilirlik ve dayanıklılık
Metin ölçeği 2.0'da taşma yok (istatistik etiketleri tek satır + ellipsis, değerler `FittedBox`). Süs daireler `ExcludeSemantics`. Arama hapı ve "Tümünü gör" ≥ 48 dp. Hareket azaltma tüm animasyonları kapatır. Yüklenme/boş/hata durumlarının üçü de tanımlıdır (`05` §1 dört durum kuralı).

## 7. Test planı (`test/home_redesign_test.dart`; D-1…D-9 aynen)
1. İstatistikler gerçek veriyi gösterir (3 ilan: 2 kayıp 1 bulunan → 3/2/1); yüklenirken "–".
2. `ItemsProvider.activeCount/countOf/recent`: sıralama ve sınır (3), süresi dolmuş ilan hariç.
3. Son ilanlar: ilanlar görünür, "Tümünü gör" İlanlar sekmesini ister (`onOpenTab(AppTab.items)`), ilana dokununca detay açılır.
4. Boş durum metni; yüklenirken iskelet kartlar (ağaçta `_SkeletonCard` benzeri anahtar).
5. Arama hapı İlanlar sekmesini ister.
6. "Nasıl çalışır?" user/viewer/misafirde var, moderator/admin'de yok.
7. Misafirde AppBar'da "Aramıza katıl" kapsülü ve ikon var (§2.1); gövdede davet bandı yok; oturumluda hiçbiri yok.
8. Metin ölçeği 2.0 ve 320×568: tüm rollerde taşma yok.
9. Tek "Bulan Var" metni (üst çubuk).

## 8. Kabul kriterleri
Yeni bölümler görünür ve veriyle çalışır; mevcut testler geçer; `flutter analyze` yeni sorun üretmez; belgeler güncel; **cihazda gözle denenmediyse açıkça yazılır**.

## Süreç kaydı (PDD izlenebilirliği)
| Tarih | Olay |
|---|---|
| 2026-12-20 | Prompt v1 yazıldı (kullanıcı isteği: ana sayfadan başla, çok profesyonel, hiçbir şey sıradan durmasın; ekran görüntüsü: alt yarı boş). Kod bu şartnameden sonra yazılacak. |
| 2026-12-20 | Kod: `ItemsProvider.activeCount/countOf/recent`, yeni `lib/screens/home/home_sections.dart` (`HomeHero`, `HomeStats`, `RecentItemsSection`, `HowItWorks`, iskelet/boş kart), `DashboardScreen` bu bölümlerle yeniden kuruldu (eski `_Hero` silindi), `GuestPrompt` yenilendi (ikon kutusu + "Aramıza katıl" başlığı, `title` parametresi), üst çubuğa logo eklendi. |
| 2026-12-20 | Sapmalar: (1) şartnamedeki "hata varsa ince hata bandı" yalnız liste boşken gösterilir (veri varken sessiz); (2) hero'daki eski soluk `travel_explore` ikonu yerine 3 dekoratif daire; (3) adım ikonları `campaign_outlined / link / verified_outlined`. |
| 2026-12-20 | Test: `test/home_redesign_test.dart` (H-1…H-10, 22 test). Mevcut 4 testin yalnız **pencere boyu büyütüldü** (D-7, N-2, G-8; yeni bölümler kartları 800×600 dışına itti) ve `drop_off` D-9'un sarmalayıcısı `wrapRef` → `wrapAll` yapıldı (DashboardScreen artık `ItemsProvider` ister); davranış değişmedi. Test bulguları: `testWidgets` içinde gerçek `Future.delayed` testi **kilitliyor** (sahte zaman) — kullanılmamalı; macOS'ta `timeout` komutu yok, `flutter test --timeout` kullanılır. Tüm testler geçti (**422**), analiz yeni sorun üretmedi. **Cihazda gözle denenmedi** (gradyan/gölge/sayaç animasyonu yalnız gerçek ekranda doğrulanır). |
| 2026-12-20 | **Ek istek (kullanıcı):** "Aramıza katıl" için sağ üste ikon; ana sayfa açılınca yazı görünsün, sonra animasyonla ikona gidip kapansın; giriş/kayıt ikondan yapılsın. §2.1 yazıldı. Kod bu şartnameden sonra yazılacak. |
| 2026-12-20 | Kod: `lib/widgets/guest_invite.dart` (`GuestInviteBanner`: tek `AnimationController` 4 sn, 3,2 sn bekleme + 0,8 sn uçuş; uçuşta `OverlayEntry` kopyası ikon merkezine kayar/küçülür/solar, orijinal yükseklik 1→0; `showGuestSheet`), `DashboardScreen` StatefulWidget oldu (AppBar `person_add_alt_1` ikonu + `Badge`, kapanınca bir kez nabız `_PulseOnce`). Hareket azaltmada bant statik kalır. |
| 2026-12-20 | Test: `test/guest_invite_test.dart` (I-1…I-8: bekleme, uçuş, yön, bant düğmeleri, ikon alt sayfası, hareket azaltma, oturumlu, sızıntı yok); eski G-3, G-8, H-8 bandın artık kapanmasına göre güncellendi (H-8b ayrıldı). Tüm testler geçti (**431**), analiz yeni sorun üretmedi. Not: aynı testte ikinci `pumpWidget` açık alt sayfayı korur — durumlar ayrı testlere bölünmeli. **Cihazda gözle denenmedi** (uçuş yolu/hızı yalnız gerçek ekranda değerlendirilir). |
| 2026-12-20 | **Düzeltme (kullanıcı):** gövde bandı istenmedi; istenen: ikonun solunda sağa kayan "Aramıza katıl" yazısı, yazı kaybolunca ikon rengi güzelce değişsin. §2.1 yeniden yazıldı. |
| 2026-12-20 | **İkinci düzeltme (kullanıcı):** yazı ikonla **bitişik** olsun, renkler uyumlu/profesyonel olsun (turuncu hap + teal ikon uyumsuzdu) → tek kapsül, tek renk ailesi (§2.1). **Giriş animasyonu yönü:** içerikler **yukarıdan aşağıya** gelsin → `FadeSlideIn` varsayılan `offset` işareti ters çevrildi (−16: yukarıdan başlayıp yerine iner; dokunulan tüm sayfalarda tutarlı). |
| 2026-12-20 | Kod: `GuestJoinAction` tek bitişik kapsül oldu (`Material`+`StadiumBorder`, zemin `primaryContainer`→`primary`, yazı/ikon `onPrimaryContainer`→`onPrimary`, turuncu hap ve rozet kaldırıldı; yazı `maxWidth 110` + `FittedBox` ile dar ekranda taşmaz). `FadeSlideIn` varsayılan `offset` −16 (yukarıdan aşağıya). |
| 2026-12-20 | Test: `guest_invite_test.dart` (I-1 bitişiklik, I-3 kapsül rengi geçişi) güncellendi; H-9 taşma testleri dar ekran/2× yazıda yakaladığı gerçek taşmayı gösterdi ve düzeltildi. Tüm testler geçti (**431**). **Cihazda gözle denenmedi** (renk geçişi ve kayış hızı yalnız gerçek ekranda değerlendirilir). |
| 2026-12-20 | **Ek istek (kullanıcı):** alt sayfa çok şık olsun, logo vb. içersin; AppBar başlıkları büyüsün. §2.1'e alt sayfa tasarımı, `visual-design.md` AppBar başlık boyutu (28 sp) yazıldı. Kod bu şartnameden sonra. |
| 2026-12-20 | Kod: `showGuestSheet` yeniden tasarlandı (logo + hâle, başlık/alt metin, 3 avantaj satırı, 52 px düğmeler, "Şimdilik göz atmaya devam et", kaydırılabilir, 28 köşe). `AppTheme.appBarTheme`: başlık 28 sp w800, `toolbarHeight` 68; ana sayfa logosu 38 px. |
| 2026-12-20 | Test: I-9 (logo/avantajlar/kapatma), I-10 (320×568 ve 2× yazıda taşma yok), I-11 (başlık ≥ 28 sp). Tüm testler geçti (**445**), analiz yeni sorun üretmedi. **Cihazda gözle denenmedi** (hâle ve başlık oranı yalnız gerçek ekranda değerlendirilir). |
| 2026-12-21 | `HomeStats` ortak `StatsRow/StatCard` bileşenini kullanır (İlanlarım ile paylaşılır, `user-role.md` §5c); görünüm ve test sonuçları aynı. |

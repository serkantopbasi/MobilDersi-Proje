# PROMPT 10 – Hareket (Animasyon) Sistemi ve Profesyonel Alt Gezinme Çubuğu  ·  Sürüm 1

> Üretim sırası: bu prompt → kod → test → "Süreç kaydı" güncellemesi. Üst belgeler: `visual-design.md` (renk/şekil), `navigation-dashboard.md` §5.2.1 (çubuğun temel şartnamesi; bu belge onu **geliştirir**, davranışı değiştirmez).
> Bu prompt veri, rol, doğrulama ve gezinme **kurallarını değiştirmez**.

## 1. Rol ve bağlam
Sen kıdemli bir Flutter/Material 3 mühendisisin. Arayüz (bkz. `visual-design.md`) durağan; ekranlar aniden beliriyor, alt çubuk işlevsel ama sıradan. Hedef: **ölçülü, hızlı, profesyonel** hareket. Yeni paket **eklenmez**; yalnız Flutter'ın dahili animasyon araçları kullanılır.

## 2. Amaç, kapsam, kapsam dışı
- **Kapsam içi:** hareket belirteçleri (`AppMotion`), `FadeSlideIn` bileşeni, ana sayfa/ilan listesi/açılış ekranı giriş animasyonları, sekme geçişinde yumuşak solma, alt çubuğun yeniden tasarımı (cam efekti, ikon animasyonu, vurgulu "İlan Ver" düğmesi, dokunsal geri bildirim).
- **Kapsam dışı:** sayfa geçiş animasyonlarının (Zoom/Cupertino) değiştirilmesi, Lottie/Rive, ses, ağır parçacık efektleri.

## 3. Hareket belirteçleri (`AppMotion`, `lib/core/app_theme.dart`)
| Ad | Değer | Kullanım |
|---|---|---|
| `fast` | 180 ms | sekme solması, küçük geri bildirim |
| `normal` | 360 ms | giriş animasyonu |
| `slow` | 600 ms | açılış ekranı unsurları |
| `stagger` | 55 ms | art arda gelen öğeler arası gecikme |
| `maxStaggered` | 8 | bundan sonraki öğeler **gecikmesiz/animasyonsuz** (uzun listede yavaşlık yok) |
| eğri | `Curves.easeOutCubic` (giriş), `Curves.easeOutBack` (ikon sıçraması) | |
**Kural:** `MediaQuery.disableAnimations` açıksa tüm bu animasyonlar **atlanır** (içerik anında tam görünür). Animasyon asla içeriği veya dokunmayı engellemez.

## 4. `FadeSlideIn` (`lib/widgets/fade_slide_in.dart`)
`FadeSlideIn({child, delay = 0, offset = 16, scaleFrom = 1, enabled = true})`: çocuğu **bir kez** görünür yapar: opaklık 0→1, dikey kayma `offset`→0, isteğe bağlı ölçek `scaleFrom`→1. `TweenAnimationBuilder` + `Interval` ile uygulanır (**zamanlayıcı/`Future.delayed` yok**). `Opacity(alwaysIncludeSemantics: true)`: erişilebilirlik ağacı animasyon sırasında da dolu kalır. Dokunma hedefi animasyon sırasında da çalışır.

### 4.1 Sekmede yeniden oynatma (2026-12-20, hata düzeltmesi)
**Sorun:** `IndexedStack` tüm sekmeleri açılışta kurduğundan, İlanlar/Profil gibi sekmelerin giriş animasyonu kullanıcı sekmeye geçmeden **ekran dışında bitiyordu**; sekmeye geçince animasyon görünmüyordu.
**Kural:** Bir sekme **her seçildiğinde** (başka sekmeden ona geçişte) o sekmedeki tüm `FadeSlideIn` animasyonları baştan oynar. Sayfa durumu (arama metni, kaydırma, filtre) **korunur** — sayfa yeniden kurulmaz.
**Mekanizma:** kabuk her sekmeyi bir `TabReplay(generation)` (InheritedWidget) ile sarar; sekme seçilince o sekmenin `generation` değeri artar; `FadeSlideIn` bu değeri okur ve değişince animasyonunu yeniden başlatır. Hareket azaltmada etkisizdir. Sekme geçiş solması da yukarıdan aşağı (−8 px).

## 5. Uygulama yerleri
- **Ana sayfa:** karşılama kartı, bölüm başlığı, sonra kartlar sırayla (her biri `stagger` kadar sonra) yukarıdan solarak gelir.
- **İlan listeleri** (İlanlar, İlanlarım): ilk `maxStaggered` kart sırayla gelir; sonrakiler animasyonsuz.
- **Açılış ekranı:** ad yukarıdan solar; logo %85'ten büyüyerek solar (gecikme 150 ms); çubuk dolumu mevcut. Toplam süre değişmez (2 sn).
- **Sekme geçişi** (`AppShell`): içerik `IndexedStack` kalır (durum korunur) ama sekme değişince tüm gövde `fast` sürede 0.0→1 solar ve 8 px yukarı kayar.

## 6. Alt gezinme çubuğu (yeniden tasarım) – `_FloatingNavBar`
**Korunanlar (testler buna bağlı):** Material 3 `NavigationBar` + `NavigationDestination`; sekme sayısı/sırası roldan; `selectedIndex`/`onDestinationSelected`; etiketler her zaman görünür; yüzen (kenarlardan 16, köşe 28).
**Yenilikler:**
1. **Cam efekti:** `BackdropFilter(blur σ=18)`; zemin `surfaceContainerHigh` %82 opaklık; 1 px `outlineVariant` hat çizgisi; gölge daha yumuşak (`shadow` %12, blur 28, offset (0, 10)).
2. **İkon animasyonu:** seçilen sekmenin ikonu `normal` sürede 0.75→1 ölçeğinde **`easeOutBack` ile sıçrayarak** belirir; seçili ikon `selectedIcon`, rengi `onPrimaryContainer`.
3. **Etiket:** seçili etiket w700 + `primary`; seçili olmayan w500 + `onSurfaceVariant`, 11 sp.
4. **Vurgulu "İlan Ver" (`AppTab.create`):** ikonu, diğerlerinden ayrışan **turuncu hap** (44×32, `tertiary`→`tertiary` %80 gradyan, beyaz artı ikonu, hafif turuncu gölge). Seçiliyken ayrıca sıçrar. Seçili sekme "İlan Ver" ise M3 gösterge hapı **şeffaf** yapılır (çift hap görünmesin).
5. **Dokunsal geri bildirim:** sekme değişiminde `HapticFeedback.selectionClick()`; aynı sekmeye tekrar dokunmada yok.
6. Yükseklik 72. Renkler yalnız temadan (sabit renk yok). 360 px'te 5 sekme taşmaz; metin ölçeği 2.0'da hata yok.
7. Bildirim rozeti için yer: `AppDestination` değişmez; rozet `messaging-notifications` modülünde (kapsam dışı).

## 7. Erişilebilirlik
Hareket azaltma tercihi tüm animasyonları kapatır; sekmelerin `Semantics` etiketi aynı kalır (etiket + seçili); "İlan Ver" vurgusu renk dışında konum ve etiketle de ayırt edilir.

## 8. Test planı (`test/motion_test.dart`, mevcut gezinti testleri aynen geçmeli)
1. `FadeSlideIn`: başta opaklık 0, süre sonunda 1; çocuk her zaman ağaçta ve dokunulabilir; `disableAnimations` ile anında 1.
2. `enabled: false` ise animasyon yok.
3. `FadeSlideIn` semantics: opaklık 0 iken bile çocuk anlam ağacında.
4. `AppMotion` değerleri tabloya uygun.
5. Alt çubuk: `NavigationBar` var, sekme sayısı roldan; "İlan Ver" ikonu özel hap; seçili "İlan Ver"de gösterge şeffaf, diğerinde `primaryContainer`.
6. Sekme değişimi `HapticFeedback.selectionClick` çağırır (platform kanalı dinlenir); aynı sekmeye dokunma çağırmaz.
7. Sekme geçişinde durum korunur (IndexedStack) ve gövde solarak gelir (opaklık <1 → 1).
8. Ana sayfa taşma testi (%200 yazı) animasyon varken de geçer.

## 9. Kabul kriterleri
`flutter analyze` yeni sorun üretmez; tüm testler geçer; doküman 05 §1–2 ve `navigation-dashboard.md` §3.1 güncel; cihazda denenmediyse bu açıkça yazılır.

## Süreç kaydı (PDD izlenebilirliği)
| Tarih | Olay |
|---|---|
| 2026-12-20 | Prompt v1 yazıldı (kullanıcı isteği: şık animasyonlar + alt çubuğu çok profesyonel yap; PDD güncellensin). Kod bu şartnameden sonra yazılacak. |
| 2026-12-20 | Kod: `AppMotion` (app_theme), `FadeSlideIn` (+`staggered`), `FloatingNavBar` (`lib/widgets/floating_nav_bar.dart`, kabuktaki özel çubuk buraya taşındı), `_FadeIndexedStack` (`AppShell`); animasyon uygulandı: ana sayfa, İlanlar, İlanlarım, açılış ekranı. |
| 2026-12-20 | Sapmalar: (1) çubuk ayrı dosyaya taşındı ve herkese açık oldu (`FloatingNavBar`); (2) vurgulu "İlan Ver" hapının ikinci gradyan rengi sabit renk yerine `Color.lerp(tertiary, onTertiary, 0.2)`; (3) yeni gösterge-rengi testi tema üzerinden doğrulanır. |
| 2026-12-20 | Test: `test/motion_test.dart` (M-1…M-8) eklendi. Test bulgusu: `IndexedStack` gizli sekmeleri sahne dışına aldığından M-8'de `skipOffstage: false` gerekti (kod hatası değil). Tüm testler geçti (**391**), analiz yeni sorun üretmedi. **Cihazda gözle denenmedi** (cam bulanıklığı, sıçrama ve dokunsal titreşim yalnız gerçek cihazda doğrulanabilir). |
| 2026-12-20 | `FadeSlideIn` giriş yönü **yukarıdan aşağıya** oldu (varsayılan `offset` −16; kullanıcı isteği). Süre/curve aynı. |
| 2026-12-20 | **Hata bildirimi (kullanıcı): "animasyonlar gelmemiş".** Neden: `IndexedStack` sekmeleri açılışta kurduğu için giriş animasyonları ekran dışında bitiyordu. §4.1 eklendi (sekme seçilince yeniden oynatma, `TabReplay`). |
| 2026-12-20 | Kod: `TabReplay` (InheritedWidget, `fade_slide_in.dart`), `FadeSlideIn` değişen `generation`'da yeniden oynar (`TweenAnimationBuilder` anahtarı), `AppShell._select` sekme başına sayaç artırır; sekme solaması −8 px. Test: M-9 (yeniden oynama + arama metni durumu korunur). Tüm testler geçti (**440**). **Cihazda gözle denenmedi.** Not: hot reload yeni başlangıç animasyonlarını göstermez; tam yeniden başlatma (`R`/run) gerekir. |

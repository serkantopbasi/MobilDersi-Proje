# PROMPT 09 – Açılış (Splash) Ekranı  ·  Sürüm 1

> Üretim sırası: bu prompt → kod → test → "Süreç kaydı" güncellemesi. Üst belge: `docs/05-ui-ux-guidelines.md` (S-00). Görsel dil: `visual-design.md`.

## 1. Rol ve bağlam
Sen kıdemli bir Flutter geliştiricisisin. **Bulan Var** uygulaması açıldığında kullanıcı, uygulamanın içine girmeden önce **tek bir açılış sayfası** görmelidir. Yeni paket eklenmez; Firestore/Firebase erişimi yoktur.

## 2. Amaç, kapsam, kapsam dışı
- **Amaç:** marka kimliğini gösteren, kısa süreli, tek seferlik karşılama.
- **Kapsam içi:** `SplashScreen` (`lib/screens/splash/splash_screen.dart`), `main.dart` akışına bağlanması.
- **Kapsam dışı:** yerel (native) başlatma ekranı (iOS LaunchScreen / Android splash) değişikliği, ses, animasyon paketi, oturum mantığı değişikliği.

## 3. Görünüm
- Zemin **beyaz** ve **sol üstte çeyrek daire süsü**: ikisi de ortak `BrandScaffold` bileşeninden gelir (`visual-design.md` §5.7), giriş ekranıyla birebir aynıdır; açık/koyu sistem temasından bağımsız.
- Ortada dikey sıra (kullanıcı tarifi: logo ortada, isim logonun üstünde, çubuk altta): uygulama adı **"Bulan Var"** (`displayMedium` – 45 px (punto açıkça verilir), w700, birincil renk; tek satır, sığmazsa `FittedBox` ile küçülür) → 16 boşluk → **logo** (`assets/logo/logo.png`, yükseklik 140) → 40 boşluk → **yatay dolum çubuğu** (genişlik 220, yükseklik 8, köşe yuvarlak, `primary` dolgu, `primaryContainer` iz).
- **Giriş animasyonu:** ad yukarıdan solarak, logo %85'ten büyüyerek solarak gelir (`FadeSlideIn`, `motion-navigation.md` §5).
- Çubuk **0 → 1** doğrusal dolar (`TweenAnimationBuilder`, süre **2 sn**, `Curves.easeInOut`). Dolum bitince `onFinished` çağrılır.
- İçerik `contentMaxWidth` ile sınırlı ve ortalı; yatay ekranda taşmaz (`SingleChildScrollView` + `Center`).

## 4. Akış
`MyApp.home` = `StartupGate`: önce `SplashScreen`; `onFinished` ile `AuthGate`'e geçer (yalnız **bir kez**; geri dönüş yok, `AnimatedSwitcher` 300 ms solma). Splash sırasında oturum ve veri sağlayıcıları arka planda başlayabilir; `AuthGate` kendi yükleniyor durumunu korur. Geri tuşu splash'ta uygulamadan çıkar (gezinme yığını yok).

## 5. Erişilebilirlik
Logo `Semantics(label: 'Bulan Var logosu')`; çubuk `Semantics(label: 'Yükleniyor', value: yüzde)`. Hareket azaltma tercihinde (`MediaQuery.disableAnimations`) çubuk anında dolu gösterilir ve süre 600 ms'ye iner (içeriğin okunması için kısa bekleme).

## 6. Test planı (Firebase'siz)
1. "Bulan Var" logonun üstünde; logo ve `LinearProgressIndicator` görünür; zemin beyaz.
2. Başlangıçta değer 0, 1 sn sonra 0–1 arasında, 2 sn sonunda 1; `onFinished` **tam bir kez** çağrılır.
3. `StartupGate`: önce splash, süre dolunca `AuthGate` yerine verilen yer tutucu (`homeBuilder`) görünür.
4. Koyu sistem temasında da zemin beyaz.
5. Metin ölçeği 2.0, 320×568 ve 640×360'ta taşma yok; ad ekran genişliğini aşmaz.
6. `disableAnimations` ile süre kısalır.

## 7. Kabul kriterleri
Uygulama açılınca önce splash görünür, ~2 sn sonra giriş/ana sayfa açılır; `flutter analyze` yeni sorun üretmez; testler geçer; doküman 05 S-00 satırı ve süreç kaydı güncel; cihazda denenmediyse bunu açıkça yaz.

## Süreç kaydı (PDD izlenebilirliği)
| Tarih | Olay |
|---|---|
| 2026-12-20 | Prompt v1 yazıldı (kullanıcı isteği: beyaz zemin, ortada logo, üstünde/altında ad ve yatay dolum çubuğu; sonra uygulama). Kod bu şartnameden sonra yazılacak. |
| 2026-12-20 | Kod: `SplashScreen`, `StartupGate` (`main.dart`; `MyApp.home` artık `StartupGate`). Sapma: tarifteki "ismi logonun üstünde" ifadesi aynen uygulandı (ad → logo → çubuk); `StartupGate`'e yalnız test için `homeBuilder`/`splashDuration` parametreleri eklendi. |
| 2026-12-20 | Test: `test/splash_screen_test.dart` (SP-1…SP-6, 8 test). Tüm testler geçti, analiz yeni sorun üretmedi. Native başlatma ekranı değişmedi, yani Flutter yüklenmeden önceki an cihazın varsayılan ekranıdır. **Cihazda gözle denenmedi.** |
| 2026-12-20 | Splash, `BrandScaffold`'a taşındı (beyaz zemin + sol üst çeyrek daire; giriş ekranıyla ortak). Davranış ve süre değişmedi. |
| 2026-12-20 | Süs tek renge indirildi ve tüm uygulama sayfalarına yayıldı (`visual-design.md` §5.7); splash görünümü aynı bileşenden gelir. |
| 2026-12-20 | Ad ve logoya giriş animasyonu eklendi (`FadeSlideIn`); toplam süre ve akış aynı. |
| 2026-12-25 | **Düzeltme (kullanıcı):** logonun üstündeki "Bulan Var" yazısı büyütüldü: 45 px (`displayMedium`). Neden küçüktü: `AppTheme.light()` doğrudan kullanıldığında stillerde punto bulunmaz; `headlineMedium` 28 px yerine varsayılan 14 px çiziliyordu. Punto artık açıkça veriliyor. Dar ekran ve büyük metin ölçeği için `FittedBox(scaleDown)` eklendi; SP-1 ve SP-5 testleri genişletildi. |

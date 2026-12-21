# PROMPT 11 – Misafir (İzleyici) Erişimi: Girişsiz Doğrudan Uygulamaya Giriş  ·  Sürüm 1

> Üretim sırası: bu prompt → `firestore.rules` → provider/kapsamlar → ekranlar → testler → "Süreç kaydı". Etkilenen belgeler: `06-authentication-authorization.md`, `05` §2, `navigation-dashboard.md`.
> Kullanıcı kararı (2026-12-20): *"Uygulamayı ilk indiren kişi login sayfasıyla karşılaşmasın, İzleyici modunda direkt uygulamaya girsin."*

## 1. Rol ve bağlam
Sen kıdemli bir Flutter + Firebase mühendisisin. Bugüne dek oturum yoksa `AuthGate` doğrudan `LoginScreen` gösteriyordu. Yeni davranış: **oturum yoksa kullanıcı "misafir" olarak uygulamaya girer** ve `viewer` (izleyici) deneyimini görür; giriş/kayıt isteğe bağlıdır ve gerektiğinde önerilir. Yeni paket eklenmez; **anonim Firebase girişi kullanılmaz** (aşağıda gerekçe).

## 2. Tasarım kararları
| Karar | Seçim | Gerekçe |
|---|---|---|
| Misafir kimliği | **Oturumsuz** (Firebase Auth'ta kullanıcı yok); istemcide `AuthProvider.isGuest = !isSignedIn && !initializing` | Anonim hesap, kullanılmayan binlerce `uid` ve ek yetki yüzeyi doğurur. |
| Veri erişimi | `firestore.rules` **genel okumaya** açılır: yalnız referans veriler ve **`active`** ilanlar | Misafir yalnızca herkese açık bilgiyi görür. |
| Yazma | Misafir **hiçbir şey yazamaz** (kurallar zaten `signedIn()` ister) | |
| Rol / kabuk | Misafir `viewer` **kartlarını** görür ama **alt gezinme çubuğu ve Profil yoktur** (2026-12-20): tek sayfa = Ana Sayfa; İlanlar, arama alanına/kartlara dokununca **ayrı sayfa olarak** açılır (§4.5) | `navigation-dashboard.md` §4 |
| Giriş daveti | **Tek kaynak:** AppBar "Aramıza katıl" kapsülü → logolu alt sayfa (`showGuestSheet`); ayrıca yalnız **bulunan ilan detayında** bağlamsal kart (`GuestPrompt`). Profil/ana sayfa kartı yok. | Zorlama yok. |

## 3. Güvenlik kuralları (`firestore.rules`)
- `categories`, `districts`, `neighborhoods`, `drop_off_points`: `allow read: if true;` (yazma kuralları değişmez; hâlâ yalnız admin/moderatör).
- `items`: `allow read: if resource.data.status == 'active' || (signedIn() && (resource.data.createdBy == request.auth.uid || isModerator()));`
  Yani **girişsiz** okuma yalnız `active` ilan; `pending/rejected/closed...` ilanlar yalnız sahibine ve ekibe.
- `users`, `claims`, `matches`, `handovers` ve varsayılan "hepsi kapalı" kuralı **değişmez**.
- Misafir sorgusu (`where status == active`) kurala uyar; sorguda kurala uymayan belge çıkabilecek filtre yoktur.
- **Yayınlama:** kural dosyası canlıya **kullanıcı onayıyla** (`firebase deploy --only firestore:rules`) alınır; yayınlanmamışsa misafirin listesi "izin yok" hatası verir (uygulama bunu hata bandı + yeniden dene ile gösterir).

## 4. İstemci davranışı
### 4.1 Akış (`AuthGate`, `main.dart`)
`initializing` → spinner · oturum yok → **misafir kabuğu** (`AppShell`, `LoginScreen` değil) · oturum var + profil yok + `busy` → spinner · `isBlocked` → `BlockedScreen` · aksi halde normal kabuk. Misafir → giriş yapınca `AuthGate`, açık kalan giriş/kayıt rotalarını **kapatır** (`popUntil(isFirst)`) ve normal kabuğa geçer. Çıkış yapınca kullanıcı login'e değil **misafir ana sayfaya** döner.
### 4.2 `AuthProvider`
`bool get isGuest => !isSignedIn && !initializing;` (test sahtesi `FakeAuthProvider.isGuest` varsayılan `false`).
### 4.3 Akışlar (`ItemsScope`, `ReferenceScope`, `ClaimsScope`)
- `ReferenceScope` zaten girişsiz çalışabilir (kurallar açılınca).
- `ItemsScope`: misafirken `ItemsProvider.startGuest()` (yalnız `active` akışı; `mine`/`pending` yok). Girişte `start(uid…)`, çıkışta `startGuest()`; `restart()` misafirde de çalışır.
- `ClaimsScope`: misafirde akış **açılmaz** (viewer gibi).
### 4.4 Ekranlar
- **Kabuk:** `role = profile?.role ?? (isGuest ? viewer : null)`.
- **Ana sayfa (misafir):** "Hoş geldin" + "Misafir" hapı, arama alanı, istatistikler, `viewer` kartları (İlanlara göz at, Teslim noktaları), son ilanlar, nasıl çalışır; davet yalnız AppBar kapsülündedir (`home-redesign.md` §2.1). Gövdede davet bandı **yoktur**.
- **Profil (misafir):** yoktur (§4.5); misafire özel profil paneli (`_GuestProfile`) **ölü kod olduğundan silindi** (2026-12-21).
- **İlan detayı (misafir):** yalnız okuma; eylem düğmesi yok; "Bu eşya senin mi? Talep etmek için giriş yap" bandı + "Giriş yap" düğmesi.
- Giriş/Kayıt ekranları mevcut davranışını korur; misafir kabuğundan `Navigator.push` ile açılır ve geri tuşuyla misafire dönülür.

### 4.5 Misafir kabuğu: alt çubuk ve Profil yok (2026-12-20, kullanıcı isteği)
- Misafirde **alt gezinme çubuğu gösterilmez**, **Profil sekmesi yoktur**. Kabuk yalnız Ana Sayfa'yı gösterir; giriş/kayıt, AppBar'daki "Aramıza katıl" kapsülünden yapılır (`home-redesign.md` §2.1).
- **İlanlar** misafirde sekme değil, **ayrı sayfadır** (`Navigator.push`, geri oku ile ana sayfaya dönülür). Açan yerler: hero'daki **arama alanı** ("Kayıp ya da bulunan eşya ara…" — dokununca gider), "İlanlara göz at" kartı, "Son ilanlar › Tümünü gör".
- Giriş yapılınca (`isGuest` → false) kabuk normal rolle, alt çubuklu görünür; açık rotalar kapanır (mevcut davranış).
- `RoleAccess` tablosu değişmez (oturumlu `viewer` hâlâ 3 sekme görür); yalnız **oturumsuz** kabuk farklıdır. `ProfileStubScreen` misafir dalı **kaldırıldı** (erişilemez, tekrar eden ölü kod).

### 4.6 İnceleme bulguları ve düzeltmeler (2026-12-21)
Misafir akışı (animasyon, sayfalar, filtre, kabuk, sağlayıcılar, kurallar) uçtan uca gözden geçirildi:
| # | Bulgu | Karar |
|---|---|---|
| 1 | `_GuestProfile` ve `ProfileStubScreen` misafir dalı artık **erişilemez** (Profil sekmesi misafirden kalktı) | **Silindi**; G-4 (eski) kaldırıldı |
| 2 | `ItemsProvider.stop()` arama metnini ve ilçe/kategori filtresini **sıfırlamıyordu**: çıkış yapan kullanıcının filtresi sonraki misafire/kullanıcıya sızıyordu | `stop()` sıfırlar; `restart()` ("Yeniden dene") kullanıcının aramasını **korur**; yeni **G-4** |
| 3 | `AppShell` misafir için gereksiz `viewer` rolü ve sekme tablosu hesaplıyordu | Misafir dalı en başa alındı; `UserRole` bağımlılığı kalktı |
| 4 | Davet birden çok yerde tekrarlanıyordu (profil paneli, ana sayfa bandı, kapsül, alt sayfa) | Tek kaynak: AppBar kapsülü + alt sayfa; bağlamsal tek istisna bulunan ilan detayı (§4.4) |
| 5 | Bu belgede ve `05`, `modules/navigation-dashboard`, `home-redesign`, `visual-design` içinde eskimiş ifadeler (3 sekme, Profil sekmesi, davet bandı) | Güncellendi |
| — | Doğrulananlar (değişiklik gerekmedi): giriş yapınca açık rotalar kapanır; ilanlar yalnız `active`; kategori/ilçe herkese açık; kapsam akışları misafirde açılmaz; hareket azaltmada kapsül statik; İlanlar sayfası geri okuyla döner | — |

## 5. Kapsam dışı
Anonim Auth, misafir favori/arama geçmişi saklama, "devam etmek için giriş yap" kapıları olan yeni eylemler (talep/şikayet zaten viewer'a kapalı), deep-link.

## 6. Test planı
1. `AuthProvider.isGuest`: initializing true iken false; oturum yokken true; oturum varken false.
2. `AuthGate`/kabuk: misafir → `AppShell` (LoginScreen yok), **alt çubuk ve Profil yok**; oturumlu `user` → 5 sekme.
3. Misafir ana sayfa: viewer kartları; AppBar kapsülü → alt sayfa → "Giriş yap" `LoginScreen`'i, "Kayıt ol" `RegisterScreen`'i açar, geri misafire döner.
4. Arama/filtre: "Yeniden dene" korur; çıkış/kullanıcı değişimi (`stop`) sıfırlar (G-4).
5. `ItemsProvider.startGuest`: yalnız `active` akışı; `myItems` boş; `restart()` çalışır; giriş yapınca `start(uid)` ile `mine` akışı açılır.
6. Kapsamlar: misafirde `ClaimsScope` akış açmaz.
7. İlan detayı misafirde eylem düğmesi göstermez, giriş daveti gösterir, çökmez (`profile == null`).
8. Giriş sonrası: açık `LoginScreen` rotası kapanır ve kabuk normal rolle görünür.
9. Mevcut testler (D-9 "Profil bulunamadı" vb.) aynen geçer.
10. Kural doğrulaması: `firebase_validate_security_rules` ile sözdizimi; (emülatör testi yapılamadıysa süreç kaydında açıkça yazılır.)

## 7. Kabul kriterleri
Uygulama ilk açılışta (açılış ekranından sonra) login yerine ana sayfayı gösterir; misafir ilanlara ve teslim noktalarına göz atabilir; hiçbir yazma yapamaz; girişte/çıkışta akışlar doğru yeniden kurulur; `flutter analyze` yeni sorun üretmez; testler geçer; dokümanlar güncel; **kurallar canlıya alınmadıysa bu açıkça belirtilir**.

## Süreç kaydı (PDD izlenebilirliği)
| Tarih | Olay |
|---|---|
| 2026-12-20 | Prompt v1 yazıldı (kullanıcı: misafir/izleyici modunda doğrudan giriş; adım adım ilerle, PDD güncel kalsın). Kod bu şartnameden sonra, adımlarla yazılacak. |
| 2026-12-20 | **Adım 2/6 – kurallar:** `firestore.rules`'ta `categories/districts/neighborhoods/drop_off_points` okuması `if true`, `items` okuması `active` ilan için girişsiz açıldı. `06` tabloları güncellendi. **Doğrulanamadı:** `firebase_validate_security_rules` 403 verdi; emülatör testi yok. **Canlıya alınmadı** (kullanıcı onayı gerekir). |
| 2026-12-20 | **Adım 3/6 – AuthGate:** `AuthProvider.isGuest` eklendi; `AuthGate` StatefulWidget oldu, oturum yoksa `LoginScreen` yerine **kabuğu** (misafir) açar; girişe geçişte açık rotaları `popUntil(isFirst)` ile kapatır. `main.dart`'taki `LoginScreen` importu kaldırıldı. `FakeAuthProvider.isGuest` (varsayılan false) eklendi. |
| 2026-12-20 | **Adım 4–5/6 – akışlar ve ekranlar:** `ItemsProvider.startGuest()` (+`restart` misafirde, `loading` eşiği), `ItemsScope` misafir akışı, `AppShell` misafiri `viewer` sekmeleriyle açar, `DashboardScreen` misafir hero + `GuestPrompt` + viewer kartları, `ProfileStubScreen` misafir paneli (çıkış yok), `ItemDetailScreen` misafirde `GuestPrompt`, yeni `GuestPrompt` bileşeni, `LoginScreen` pushlanmışsa geri düğmesi. |
| 2026-12-20 | **Adım 6/6 – test:** `test/guest_access_test.dart` (G-1…G-8, 9 test). Tüm testler geçti (**400**), `flutter analyze` yeni sorun üretmedi. Test notu: `FakeAuthProvider.isSignedIn` `firebaseUser`'a bağlı olduğundan G-8'de sahte kullanıcı atandı (kod hatası değildi). Şartname §6 madde 10 (kural doğrulaması) **yapılamadı**: `firebase_validate_security_rules` 403 verdi. |
| 2026-12-20 | **Durum / açık işler:** (1) `firestore.rules` **canlıya alınmadı** — yayınlanana dek misafir listeleri izin hatası/boş görünür; (2) **cihazda gözle denenmedi**; (3) kayıt ekranındaki mevcut `popUntil` ile `AuthGate`'in `popUntil`'i birlikte güvenli, ama gerçek cihazda doğrulanmadı; (4) ilan detayında yalnız `found+active` ilanda davet gösterilir, `lost` ilanlarda davet yok (talep yalnız bulunan eşya içindir). |
| 2026-12-20 | **Kurallar yayınlandı (kullanıcı onayıyla):** hedef proje `mobilders-app` (Android/iOS yapılandırmasındaki `project_id` ile doğrulandı; doğrulama aracı yanlışlıkla `notlar-uyg` projesini hedeflediği için 403 almıştı, o projeye **dokunulmadı**). `firebase deploy --only firestore:rules` → kural dosyası hatasız derlendi ve yayınlandı (bu, önceki 403'ün yerine sözdizimi doğrulaması sağladı). Emülatör testi yok. Açık iş: misafir listesinin cihazda denenmesi. |
| 2026-12-20 | **Ek istek (kullanıcı):** misafirde alt çubuk olmasın, Profil kaldırılsın, İlanlar arama alanına basınca açılsın. §4.5 yazıldı; kod bu şartnameden sonra. |
| 2026-12-20 | Kod: `AppShell` misafirde (`profile == null && isGuest`) çubuksuz tek sayfa kurar; `openGuest(items)` İlanlar'ı `Navigator.push` ile açar (geri oku otomatik). `RoleAccess` ve oturumlu davranış değişmedi. |
| 2026-12-20 | Test: G-2 (çubuk/Profil yok), **G-9** (arama alanı → İlanlar sayfası → geri), **G-9b** (kart ve "Tümünü gör"). G-4 `ProfileStubScreen` misafir dalını doğrulamaya devam eder (savunma amaçlı). Tüm testler geçti (**442**), analiz yeni sorun üretmedi. **Cihazda gözle denenmedi.** |
| 2026-12-21 | **İnceleme (kullanıcı isteği):** misafir akışı baştan sona gözden geçirildi; §4.6'daki bulgular işlendi — ölü `_GuestProfile` silindi, filtre/arama sızıntısı düzeltildi (`stop` sıfırlar, `restart` korur), kabuk sadeleşti, belgelerdeki eskimiş ifadeler güncellendi. Test: G-4 yenilendi (eski G-4 kaldırıldı). Tüm testler geçti (**454**), analiz yeni sorun üretmedi. **Cihazda gözle denenmedi.** |

# PROMPT 02 – Giriş (Login) Ekranı  ·  Sürüm 2 (ayrıntılı şartname)

> **Bu doküman yapay zekâya verilen komutun kendisidir.** Kod yalnızca bu dokümandaki gereksinimlerden üretilir.
> Gereksinim değişirse önce bu doküman güncellenir, sonra kod. Dokümanda olmayan davranış koda eklenmez.

| Alan | Değer |
|---|---|
| Modül | Kimlik doğrulama (`docs/06-authentication-authorization.md`) |
| Önceki adım | `docs/prompts/authentication.md` (altyapı: servis, provider, kayıt) |
| Ekran | `LoginScreen` – `lib/screens/auth/login_screen.dart` |
| Etkilenen dosyalar | `lib/core/app_theme.dart` (yeni), `lib/providers/auth_provider.dart`, `lib/screens/auth/login_screen.dart`, `lib/main.dart` |
| Durum | Sürüm 2 kodlandı, otomatik testler geçti; **cihazda elle test bekliyor** |

---

## 1. Rol ve bağlam (yapay zekâya verilen talimat)
Sen kıdemli bir Flutter/Dart geliştiricisisin. "Şehir Kayıp Eşya Takip" uygulamasının **Giriş ekranını** geliştireceksin.
Altyapı: Firebase Authentication (e-posta + şifre), Cloud Firestore, durum yönetimi `provider`, Material 3.
Aşağıdaki gereksinimlerin dışına çıkma. Belirsiz bir nokta bulursan varsayımını kodun üstüne `// VARSAYIM:` yorumuyla yaz ve çıktında listele.
Tüm kullanıcı metinleri **Türkçe**, kod/sınıf/değişken adları **İngilizce** olacak.

## 2. Amaç, kapsam, kapsam dışı
**Amaç:** Kayıtlı kullanıcının e-posta ve şifresiyle güvenli ve hızlı biçimde oturum açması; şifresini unutana sıfırlama yolu sunulması; hatalı denemelerde kullanıcının yönlendirilmesi.

| Kapsam içi | Kapsam dışı (yapma) |
|---|---|
| E-posta + şifre ile giriş | Google/sosyal giriş, telefon/biyometrik giriş |
| Şifre göster/gizle | "Beni hatırla" (Firebase oturumu zaten kalıcı) |
| "Şifremi unuttum" | Rol seçimi (rol `users/{uid}.role`'dan okunur) |
| Hatalı denemede 30 sn bekleme (istemci tarafı) | Sunucu tarafı kilitleme (Firebase yönetir) |
| Açık/koyu tema, duyarlı düzen, erişilebilirlik | Dil seçimi (yalnızca Türkçe) |

## 3. Veri modelleri
- Firebase `User` (giriş sonucu). `AppUser` (`users/{uid}`: `uid`, `email`, `displayName`, `role`, `createdAt`).
- Bu ekran **veri yazmaz**, yeni koleksiyon/alan eklemez, Firestore'a erişmez.
- Ekranın kendi durumu (kalıcı değil): `obscure` (bool), `submitted` (bool, ilk gönderimden sonra true), kilit geri sayımı.

## 4. Tasarım şartnamesi

### 4.1 Tasarım belirteçleri (`lib/core/app_theme.dart` içinde `AppSpacing` ve `AppTheme`)
| Belirteç | Değer |
|---|---|
| Ekran yatay iç boşluk | 24 dp |
| İçerik azami genişliği | 420 dp (tablet/yatayda ortalanır) |
| Logo yüksekliği | 120 dp |
| Logo → başlık | 12 dp |
| Başlık → form | 32 dp |
| Alanlar arası | 16 dp |
| Alan → hata bandı / buton | 12 dp / 24 dp |
| Butonlar arası | 8 dp |
| Köşe yarıçapı (alan, buton, hata bandı) | 12 dp |
| Birincil buton yüksekliği | 52 dp (asgari dokunma alanı 48 dp'nin üstünde) |
| Başlık stili | `headlineSmall`, kalınlık `w600`, ortalı |
| Renkler | Yalnızca `Theme.of(context).colorScheme`; sabit renk kodu yok |
| Tema tohumu | `Colors.teal`; **açık ve koyu tema** (`ThemeMode.system`) |

### 4.2 Düzen (yukarıdan aşağıya)
1. Logo (`assets/logo/logo.png`) – `Semantics(label: 'Bulan Var logosu')`
2. Başlık: **"Bulan Var"** (uygulama adı; 2026-12-21'de "Kayıp Eşya Takip" yerine alındı); altında ikincil metin: "Hesabına giriş yap" (`bodyMedium`, `onSurfaceVariant`)
3. E-posta alanı → Şifre alanı
4. Hata bandı (yalnızca hata varsa)
5. "Giriş yap" butonu
6. "Şifremi unuttum" (sağa hizalı değil, ortalı metin butonu)
7. "Hesabın yok mu? Kayıt ol" metin butonu

### 4.3 Alan özellikleri
| Özellik | E-posta | Şifre |
|---|---|---|
| `labelText` | E-posta | Şifre |
| Önek ikon | `email_outlined` | `lock_outline` |
| Sonek | – | göz ikonu, `tooltip`: "Şifreyi göster" / "Şifreyi gizle" |
| Klavye | `emailAddress` | metin |
| `textInputAction` | `next` (şifreye odaklanır) | `done` (formu gönderir) |
| `autofillHints` | `email`, `username` | `password` |
| `autocorrect` / `enableSuggestions` | `false` / `false` | `false` / `false` |
| `obscureText` | – | başlangıçta `true` |
| Yükleniyorken | `enabled: false` | `enabled: false` |

`AutofillGroup` ile sarılır; **başarılı** girişte `TextInput.finishAutofillContext()` çağrılır.

## 5. Durum makinesi
| Durum | Koşul | Görünüm / davranış |
|---|---|---|
| **Boş** | Açılış | Alanlar etkin, otomatik odak **yok** (klavye ekranı kapatmasın) |
| **Girdi** | Kullanıcı yazıyor | Sunucu hatası varsa yazmaya başlayınca silinir |
| **Doğrulama hatası** | Gönderimde istemci doğrulaması başarısız | Alt-etiket hataları; ilk hatalı alana odak; **istek atılmaz** |
| **Yükleniyor** | `busy == true` | Alanlar ve tüm butonlar devre dışı; ana butonda 20 dp dönen gösterge; klavye kapalı |
| **Sunucu hatası** | Giriş başarısız | Hata bandı görünür; kimlik hatasıysa şifre alanı **temizlenir** ve odak şifreye gider; ağ hatasında alanlar **korunur** |
| **Kilitli** | Ardışık 5 kimlik hatası | Ana buton devre dışı, etiketi "Tekrar dene (N)" (N saniye geri sayım); bitince otomatik açılır |
| **Başarılı** | Giriş tamam | Ekran bir şey yapmaz; `AuthGate` ana sayfayı açar |

Doğrulama zamanı: `AutovalidateMode.disabled` başlar; **ilk gönderimden sonra** `onUserInteraction`'a geçer (kullanıcı yazarken hata anlık düzelir).

> **Uygulama kuralı (testle bulundu):** `autovalidateMode` **her `TextFormField`'a ayrı** verilir, `Form`'a verilmez. `Form` düzeyinde verilirse bir alan etkileşim görünce **tüm** alanlar doğrulanır; kimlik hatasında temizlenen şifre alanı "Şifre gerekli." hatası gösterir (W-11).

## 6. Etkileşim ayrıntıları
- **Gönderme yolları:** (a) buton, (b) şifre alanında klavye "Bitti". İkisi aynı `_submit`'i çağırır. `busy` iken veya kilitliyken `_submit` hiçbir şey yapmaz (çift dokunma koruması).
- `_submit` başında klavye kapatılır (`FocusScope.unfocus`).
- E-posta `trim()` edilir; **şifre değiştirilmez** (başındaki/sonundaki boşluk şifrenin parçası olabilir).
- **Şifremi unuttum:** önce e-posta alanı boşsa `SnackBar`: "Önce e-posta adresini yaz."; doluysa **yalnızca e-posta alanı** doğrulanır (şifre alanındaki hata görünmez); geçerliyse sıfırlama istenir; başarıda `SnackBar`: "Şifre sıfırlama bağlantısı e-postana gönderildi."
- **Kayıt ol:** hata temizlenir, `RegisterScreen` açılır. Kayıt ekranından dönülünce giriş alanları korunur.
- **Kaydırma:** içerik `SingleChildScrollView`; `keyboardDismissBehavior: onDrag`.
- Sayfa yatay (landscape) veya klavye açıkken **taşma (overflow) olmamalı**.

## 7. İstemci tarafı brute-force kısıtı (kullanıcı deneyimi önlemi)
- `AuthProvider` ardışık **kimlik hatalarını** sayar: `invalid-credential`, `wrong-password`, `user-not-found`.
- Sayaç **5'e** ulaşınca 30 sn kilit; sayaç sıfırlanır. Başarılı girişte sayaç sıfırlanır.
- **Sayılmayanlar:** `network-request-failed`, `too-many-requests`, `invalid-email`, doğrulama hataları.
- Kilit durumu uygulama açık olduğu sürece `AuthProvider`'da yaşar (ekrandan çıkıp dönmek kilidi kaldırmaz). Kalıcı değildir.
- **Bu bir güvenlik sınırı değildir**, yalnızca kullanıcıyı yavaşlatır; asıl koruma Firebase'in sunucu tarafı sınırlamasıdır (`too-many-requests`).
- Zaman kaynağı enjekte edilebilir olmalı (`DateTime Function() now`) ki test deterministik olsun.

## 8. İş kuralları ve doğrulama
| Alan | Kural | Hata metni |
|---|---|---|
| E-posta | Boş olamaz | E-posta gerekli. |
| E-posta | `x@y.z` biçimi | Geçerli bir e-posta girin. |
| Şifre | Boş olamaz | Şifre gerekli. |
| Şifre | En az 6 karakter | Şifre en az 6 karakter olmalı. |

İstemci doğrulaması geçmeden Firebase'e istek **gönderilmez**. Doğrulama `lib/core/validators.dart`'taki işlevlerle yapılır (ekranda yeniden yazılmaz).

## 9. Backend / API
- Giriş: `signInWithEmailAndPassword`. Sıfırlama: `sendPasswordResetEmail`.
- Katmanlar: `LoginScreen` → `AuthProvider` → `AuthService` → Firebase. Ekran Firebase'e **doğrudan** erişmez.
- Oturum değişimi `authStateChanges()` ile gelir; ekran oturumu kendisi yönlendirmez.

### Akış (başarılı giriş)
`Kullanıcı "Giriş yap"` → `_submit` doğrulama → `AuthProvider.signIn` (busy=true) → `AuthService.signIn` → Firebase → `authStateChanges` → `AuthProvider` profili `users/{uid}`'dan okur → `AuthGate` `HomeScreen`'i gösterir.

## 10. Güvenlik ve tehdit modeli
| Tehdit | Önlem |
|---|---|
| Kullanıcı numaralandırma | Girişte "e-posta yok" ile "şifre yanlış" **aynı mesaj**; sıfırlamada `user-not-found` da başarı gibi gösterilir |
| Şifre sızıntısı | Şifre log, `print`, hata metni, `SnackBar`, analitiğe **yazılmaz**; `obscureText`, öneri ve otomatik düzeltme kapalı |
| Deneme-yanılma | Madde 7 + Firebase sunucu sınırı |
| Ham hata gösterimi | `e.toString()`/`e.message` kullanıcıya gösterilmez; yalnızca Madde 11 tablosu |
| Yetki atlama | Ekran rol bilgisi taşımaz; yetki `firestore.rules` ile backend'de zorunlu |

## 11. Hata mesajları (`lib/core/auth_errors.dart`)
| Firebase kodu | Kullanıcıya gösterilen | Sayaç |
|---|---|---|
| `user-not-found`, `wrong-password`, `invalid-credential` | E-posta veya şifre hatalı. | artar |
| `invalid-email` | Geçerli bir e-posta adresi girin. | – |
| `user-disabled` | Bu hesap devre dışı bırakılmış. | – |
| `too-many-requests` | Çok fazla deneme yapıldı. Lütfen biraz sonra tekrar deneyin. | – |
| `network-request-failed` | İnternet bağlantısı yok. Bağlantınızı kontrol edin. | – |
| `operation-not-allowed` | E-posta/şifre girişi Firebase'de etkin değil. | – |
| kilit devreye girince | Çok fazla hatalı deneme yapıldı. Lütfen bekleyin. | – |
| diğer | Beklenmeyen bir hata oluştu. Lütfen tekrar deneyin. | – |

## 12. Erişilebilirlik
- Hata bandı `Semantics(liveRegion: true)` ile ekran okuyucuya duyurulur.
- Göz ikonu ve logo anlamsal etiket taşır (madde 4.2, 4.3).
- Dokunma hedefleri ≥ 48 dp. Renk tek başına bilgi taşımaz (hata bandında ikon + metin).
- Metin ölçeği **%200**'e kadar taşma olmadan çalışır.
- Odak sırası: e-posta → şifre → giriş → şifremi unuttum → kayıt ol.

## 13. Kenar durumlar
Çok uzun e-posta (>100 karakter) taşmaz · şifre yalnızca boşluktan oluşuyorsa gönderilir (6+ karakter) · yapıştırma ve otomatik doldurma çalışır · ağ yokken sayaç artmaz ve alanlar silinmez · istek sürerken uygulama arka plana gidip gelirse ekran tutarlı kalır · kilitliyken ekrandan çıkıp dönmek geri sayımı sürdürür · oturum açıkken bu ekran gösterilmez (`AuthGate`).

## 14. Diğer modüllerle ilişki
`RegisterScreen` (buton ile açılır) · `HomeScreen` (`AuthGate` ile açılır) · rol yönetimi (etkilemez) · `firestore.rules` (değişmez).

## 15. Kodlama standartları
Dosya/sınıf adları İngilizce, metinler Türkçe · iş mantığı `AuthProvider`'da (kilit, sayaç), ekranda yalnızca arayüz durumu · `TextEditingController` ve `FocusNode`'lar `dispose` edilir, `Timer` iptal edilir · `async` boşlukta `mounted` kontrolü · yeni paket **eklenmez** · `flutter analyze` sıfır uyarı.

## 16. Test planı
**Birim (provider, `test/auth_provider_test.dart`, sahte servis + sahte saat):**
| No | Senaryo |
|---|---|
| P-1 | 5 ardışık kimlik hatası → kilitlenir, hata mesajı kilit metnidir |
| P-2 | Ağ hatası sayacı artırmaz |
| P-3 | Başarılı giriş sayacı sıfırlar |
| P-4 | 30 sn sonra kilit açılır (sahte saat ilerletilir) |
| P-5 | Kilitliyken `signIn` servise istek **atmaz** |
| P-6 | `sendPasswordReset`: `user-not-found` → başarı, hata yok |
| P-7 | `sendPasswordReset`: ağ hatası → başarısız + Türkçe mesaj |

**Widget (`test/login_screen_test.dart`, sahte provider):**
| No | Senaryo |
|---|---|
| W-1 | Boş alanlar → doğrulama hataları, istek yok |
| W-2 | Geçersiz e-posta → uyarı, istek yok |
| W-3 | Geçerli bilgiler → `signIn` bir kez, e-posta kırpılmış, şifre değişmemiş |
| W-4 | `busy` → buton devre dışı, gösterge, **alanlar devre dışı** |
| W-5 | Hata bandı görünür |
| W-6 | Göz ikonu şifreyi gösterir/gizler, tooltip değişir |
| W-7 | Şifremi unuttum + boş e-posta → uyarı, istek yok |
| W-8 | Şifremi unuttum + geçerli e-posta → istek + başarı mesajı |
| W-9 | E-postada klavye "ileri" → odak şifre alanına geçer |
| W-10 | Şifrede klavye "bitti" → form gönderilir |
| W-11 | Kimlik hatası → şifre alanı temizlenir; e-posta korunur |
| W-12 | Kilitli → buton devre dışı, "Tekrar dene (N)" görünür |
| W-13 | 320×568 ekranda taşma yok |
| W-14 | Yatay 640×360 ekranda taşma yok |
| W-15 | Metin ölçeği 2.0, 360×640'ta taşma yok |
| W-16 | Koyu temada hatasız çizilir |

**Elle test (cihazda):** doğru giriş · yanlış şifre (şifre temizlenir) · 5 yanlış deneme (kilit) · uçak modu · şifre sıfırlama e-postasının gelmesi · uygulamayı kapatıp açınca oturum korunması · koyu tema · yatay mod.

## 17. Kabul kriterleri
- [x] P-1…P-7 ve W-1…W-16 geçiyor (29/29 toplam, doğrulama testleri dahil)
- [x] `flutter analyze` temiz
- [x] Hesap var/yok bilgisi sızmıyor
- [x] Şifre hiçbir yere yazılmıyor (kodda log/print yok)
- [ ] Cihazda elle test yapıldı

---
> **Güncelleme (2026-12-20):** Giriş ekranının zemini ve süsü `visual-design.md` §5.7'ye (`BrandScaffold`: beyaz zemin + sol üst çeyrek daire, açık tema) bağlandı; bu belgedeki alan, metin ve davranış şartnameleri değişmedi.

## Süreç kaydı (PDD izlenebilirliği)
| Tarih | Olay |
|---|---|
| 2026-12-12 | Sürüm 1: temel gereksinimler yazıldı; şifre sıfırlama ve 8 widget testi kodlandı (commit `b7b6b3d`). |
| 2026-12-13 | **Sürüm 2:** Kullanıcı geri bildirimi: "promptlar çok sade". Tasarım ölçüleri, durum makinesi, etkileşim, kilit mekanizması, tehdit modeli, erişilebilirlik ve genişletilmiş test planı eklendi. Kod bu sürüme göre güncellenecek. |
| 2026-12-13 | Sürüm 2 koda uygulandı: `app_theme.dart` (belirteçler, açık/koyu tema), `AuthProvider` kilit mekanizması (5 hata → 30 sn, sahte saat enjekte edilebilir), `LoginScreen` yeniden yazıldı (odak sırası, otomatik doldurma, hata bandı, geri sayım, şifre temizleme). |
| 2026-12-13 | Testler: `auth_provider_test.dart` (P-1…P-7), `login_screen_test.dart` (W-1…W-16). `flutter analyze` temiz, 29/29 test geçti. |
| 2026-12-13 | **Test bulgusu (W-11):** `Form` düzeyinde `autovalidateMode` verildiğinde temizlenen şifre alanı hata gösteriyordu. Doküman §6'ya kural eklendi, alan bazlı doğrulamaya geçildi. |
| – | **Bekleyen:** cihazda elle test (§16). |
| 2026-12-20 | Görsel: `Scaffold` → `BrandScaffold` (beyaz zemin, sol üst çeyrek daire, açık tema). Davranış aynı; W-16 (koyu tema) artık açık temayla çizilir ve hatasız geçer. |
| 2026-12-20 | Zemin süsü tek renk; aynı süs artık uygulamanın tüm sayfalarında (`visual-design.md` §5.7). |
| 2026-12-21 | **Düzeltme (kullanıcı):** logonun altındaki başlık "Kayıp Eşya Takip" yerine uygulamanın adı **"Bulan Var"** yapıldı; logo semantik etiketi "Bulan Var logosu". Açılış ekranı, ana sayfa ve belgelerle ad tutarlı. |

# PROMPT 03 – Kayıt (Register) Ekranı  ·  Sürüm 1 (ayrıntılı şartname)

> **Bu doküman yapay zekâya verilen komutun kendisidir.** Kod yalnızca bu dokümandaki gereksinimlerden üretilir.
> Gereksinim değişirse önce bu doküman güncellenir, sonra kod. Dokümanda olmayan davranış koda eklenmez.

| Alan | Değer |
|---|---|
| Modül | Kimlik doğrulama (`docs/06-authentication-authorization.md`) |
| Önceki adım | `docs/prompts/login-screen.md` (giriş ekranı), `docs/prompts/authentication.md` (altyapı) |
| Ekran | `RegisterScreen` – `lib/screens/auth/register_screen.dart` |
| Durum | Sürüm 1 kodlandı, otomatik testler geçti; **cihazda elle test bekliyor** (özellikle büyük harfli e-posta ve geri alma) |
| Etkilenen dosyalar | `lib/core/validators.dart`, `lib/services/auth_service.dart`, `lib/providers/auth_provider.dart`, `lib/screens/auth/register_screen.dart`, `lib/screens/auth/login_screen.dart`, `lib/widgets/` (yeni), `lib/main.dart` |

---

## 1. Rol ve bağlam (yapay zekâya verilen talimat)
Sen kıdemli bir Flutter/Dart geliştiricisisin. "Şehir Kayıp Eşya Takip" uygulamasının **Kayıt ekranını** geliştireceksin.
Altyapı: Firebase Authentication (e-posta + şifre), Cloud Firestore, `provider`, Material 3. Tasarım belirteçleri `lib/core/app_theme.dart`'tan gelir (giriş ekranıyla **aynı** boşluk, köşe ve buton ölçüleri).
Gereksinimlerin dışına çıkma. Belirsiz noktada varsayımını `// VARSAYIM:` yorumuyla yaz ve çıktında listele. Kullanıcı metinleri **Türkçe**, kod adları **İngilizce**.

## 2. Amaç, kapsam, kapsam dışı
**Amaç:** Yeni kullanıcının ad, e-posta ve şifreyle hesap oluşturması; hesabın **tutarlı** biçimde (kimlik + profil birlikte) kurulması; şifre seçerken yönlendirilmesi.

| Kapsam içi | Kapsam dışı (yapma) |
|---|---|
| Ad soyad, e-posta, şifre, şifre tekrarı | Rol seçimi (kayıtta rol **daima `user`**) |
| Şifre kuralları + canlı şifre gücü göstergesi | E-posta doğrulama bağlantısı (sonraki modül) |
| Kimlik + `users/{uid}` profilini birlikte oluşturma, hata olursa geri alma | Kullanım koşulları / KVKK onayı (ödev kapsamı dışı; gerçek yayında gerekir) |
| Girdi normalizasyonu (ad, e-posta) | Sosyal giriş, telefon doğrulama, profil fotoğrafı |
| Açık/koyu tema, duyarlı düzen, erişilebilirlik | Dil seçimi |

## 3. Veri modelleri
Yazılan doküman: `users/{uid}` (şema: `docs/04-database-design.md`)
| Alan | Değer |
|---|---|
| `email` | **küçük harfe çevrilmiş**, kırpılmış e-posta |
| `displayName` | normalize edilmiş ad soyad |
| `role` | **her zaman** `'user'` (istemci başka değer gönderemez; `firestore.rules` zorunlu kılar) |
| `createdAt` | `FieldValue.serverTimestamp()` |

> **Neden küçük harf?** Firebase Auth e-postayı küçük harfe çevirir; `firestore.rules` `users` oluşturmada `email == request.auth.token.email` ister. Kullanıcı "Ali@Ornek.com" yazıp aynen kaydedilirse kural reddeder ve **kimlik oluşur ama profil oluşmaz** (yarım hesap). Bu yüzden e-posta kaydedilmeden önce küçük harfe çevrilir.

## 4. Tasarım şartnamesi
### 4.1 Belirteçler
Giriş ekranıyla aynı (`AppSpacing`): yatay iç boşluk 24, azami genişlik 420, alanlar arası 16, köşe 12, buton yüksekliği 52. Yalnızca `colorScheme` renkleri.

### 4.2 Düzen (yukarıdan aşağıya, `AppBar` başlığı "Kayıt ol")
1. Başlık "Hesap oluştur" (`headlineSmall`, `w600`) + ikincil metin "Bilgilerini gir" (`bodyMedium`, `onSurfaceVariant`)
2. **Ad soyad** → **E-posta** → **Şifre** → *(şifre gücü göstergesi + yardım metni)* → **Şifre tekrar**
3. Hata bandı (varsa; giriş ekranındaki ile **aynı ortak bileşen**: `lib/widgets/error_banner.dart`)
4. "Kayıt ol" butonu (dolu stil, 52 dp)
5. "Zaten hesabın var mı? Giriş yap" metin butonu (ekranı kapatır)

### 4.3 Alan özellikleri
| Özellik | Ad soyad | E-posta | Şifre | Şifre tekrar |
|---|---|---|---|---|
| Önek ikon | `person_outline` | `email_outlined` | `lock_outline` | `lock_outline` |
| Klavye | metin, `TextCapitalization.words` | `emailAddress` | metin | metin |
| `textInputAction` | `next` | `next` | `next` | `done` (gönderir) |
| `autofillHints` | `name` | `email` | `newPassword` | `newPassword` |
| `autocorrect`/`enableSuggestions` | `false`/`false` | `false`/`false` | `false`/`false` | `false`/`false` |
| `obscureText` | – | – | `true` | şifre alanıyla **aynı** durum |
| Yükleniyorken | `enabled:false` | `enabled:false` | `enabled:false` | `enabled:false` |

Şifre alanında göz ikonu (tooltip "Şifreyi göster"/"Şifreyi gizle"); **tek ikon iki şifre alanını birden** gösterir/gizler. Şifre alanının altında yardım metni: "En az 8 karakter, en az bir harf ve bir rakam." `AutofillGroup` ile sarılır; **başarılı** kayıtta `TextInput.finishAutofillContext()` çağrılır.

### 4.4 Şifre gücü göstergesi (`lib/widgets/password_strength_meter.dart`)
Şifre boşken **görünmez**. Doluyken ince bir `LinearProgressIndicator` + metin "Şifre gücü: Zayıf/Orta/Güçlü". Renk: zayıf `error`, orta `tertiary`, güçlü `primary`. Renk tek başına bilgi taşımaz (metin var). `Semantics(label: 'Şifre gücü: …')`. **Gösterge yalnızca öneridir**, zorunlu kural §6'dadır.

Puanlama (`passwordStrength`, `lib/core/validators.dart`): her biri 1 puan —
uzunluk ≥ 8 · uzunluk ≥ 12 · hem küçük hem büyük harf · en az bir rakam · en az bir sembol (harf/rakam/boşluk olmayan).
**0–2 puan = Zayıf, 3 = Orta, 4–5 = Güçlü.**

## 5. Durum makinesi
| Durum | Koşul | Davranış |
|---|---|---|
| Boş | Açılış | Otomatik odak **yok**; gösterge gizli |
| Girdi | Yazıyor | Sunucu hatası yazmaya başlayınca silinir; gösterge canlı güncellenir |
| Doğrulama hatası | Gönderimde istemci doğrulaması başarısız | Alan hataları; **ilk hatalı alana** odak (sıra: ad, e-posta, şifre, tekrar); **istek yok** |
| Yükleniyor | `busy` | Alanlar ve butonlar devre dışı; ana butonda 20 dp gösterge; **geri tuşu/kapatma engellenir** (`PopScope(canPop: !busy)`); `AuthGate` profil gelene kadar yükleniyor ekranı gösterir |
| Sunucu hatası | Kayıt başarısız | Hata bandı. `email-already-in-use` ise odak **e-posta alanına**; alan değerleri **korunur** (şifreler dahil) |
| Başarılı | Kayıt + profil tamam | Ekran kapanır (`popUntil` ilk rota), `AuthGate` ana sayfayı açar |

Doğrulama zamanı: ilk gönderime kadar kapalı; sonra **alan bazında** `onUserInteraction` (`autovalidateMode` her `TextFormField`'a ayrı verilir, `Form`'a verilmez — bkz. giriş şartnamesi §6).
**Çapraz doğrulama:** Şifre alanı değişince, "Şifre tekrar" doluysa o alan **yeniden doğrulanır** (uyuşmazlık anında görünür/kaybolur).

## 6. İş kuralları ve doğrulama
| Alan | Normalizasyon (gönderimde) | Kural | Hata metni |
|---|---|---|---|
| Ad soyad | baştaki/sondaki boşluk kırpılır, art arda boşluklar teke indirilir | boş olamaz | Ad soyad gerekli. |
| | | normalize sonrası 2–60 karakter | Ad soyad 2–60 karakter olmalı. |
| | | yalnızca harf (Unicode), boşluk, `'` `’` `.` `-`; ilk karakter harf | Ad soyad yalnızca harf içermeli. |
| E-posta | kırpılır, **küçük harfe çevrilir** | boş olamaz | E-posta gerekli. |
| | | `x@y.z` biçimi, en çok 254 karakter | Geçerli bir e-posta girin. |
| Şifre | **değiştirilmez** | boş olamaz | Şifre gerekli. |
| | | en az 8 karakter | Şifre en az 8 karakter olmalı. |
| | | en az bir harf **ve** bir rakam | Şifre en az bir harf ve bir rakam içermeli. |
| Şifre tekrar | – | şifreyle birebir aynı | Şifreler eşleşmiyor. |

> Giriş ekranı **eski hesaplar için** şifre doğrulamasını 6 karakterde bırakır (`validatePassword`); yeni kayıt kuralı yalnızca **kayıtta** geçerlidir (`validateNewPassword`). İkisi karıştırılmaz.

İstemci doğrulaması geçmeden Firebase'e istek **gönderilmez**. Doğrulama ve normalizasyon `lib/core/validators.dart`'taki işlevlerle yapılır (ekranda yeniden yazılmaz): `normalizeName`, `normalizeEmail`, `validateName`, `validateEmail`, `validateNewPassword`, `passwordStrength`.

## 7. Backend / API
### 7.1 Katmanlar
`RegisterScreen` → `AuthProvider.register` → `AuthService.register` → Firebase Auth + Firestore. Ekran Firebase'e **doğrudan** erişmez.

### 7.2 Kayıt akışı (`AuthService.register`)
1. `createUserWithEmailAndPassword(email, password)` → kimlik oluşur (oturum otomatik açılır).
2. `users/{uid}` dokümanı `{email, displayName, role:'user', createdAt}` ile yazılır; ardından `updateDisplayName`.
3. **Geri alma:** 2. adım hata verirse oluşturulan kimlik `user.delete()` ile **silinir** ve hata yukarı fırlatılır. Böylece "kimlik var ama profil yok" yarım hesabı **oluşmaz**. (Silme de başarısız olursa hata yutulur, asıl hata fırlatılır.)
4. `authStateChanges` 1. adımdan hemen sonra tetiklendiği için, profil yazılana kadar `AuthGate` **yükleniyor** gösterir (`isSignedIn && profile == null && busy`); aksi halde kullanıcı kısa süre "Profil bulunamadı" ekranını görür.

### 7.3 Güvenlik kuralları (değişmez, `firestore.rules`)
`users` oluşturma: yalnızca kendi `uid`'si, alanlar yalnızca `email, displayName, role, createdAt`, `role == 'user'`, `email == request.auth.token.email`. İstemci kodu bu kuralı **aşmaya çalışmaz**, kurala uygun veri yazar.

## 8. Hata mesajları (`lib/core/auth_errors.dart`)
| Firebase kodu | Kullanıcıya gösterilen | Ek davranış |
|---|---|---|
| `email-already-in-use` | Bu e-posta ile zaten bir hesap var. | odak e-posta alanına |
| `weak-password` | Şifre en az 6 karakter olmalı. | (istemci 8 ister; bu kod yalnızca sunucu reddederse görülür) |
| `invalid-email` | Geçerli bir e-posta adresi girin. | |
| `network-request-failed` | İnternet bağlantısı yok. Bağlantınızı kontrol edin. | alanlar korunur |
| `operation-not-allowed` | E-posta/şifre girişi Firebase'de etkin değil. | |
| `permission-denied` (Firestore) | Hesap oluşturulamadı. Lütfen tekrar deneyin. | kimlik geri alınır (§7.2) |
| diğer | Beklenmeyen bir hata oluştu. Lütfen tekrar deneyin. | |

> **Not (VARSAYIM):** Kayıtta `email-already-in-use` hesap varlığını ele verir (kullanıcı numaralandırma). Bu, e-posta/şifre kaydında standart ve kabul edilen bir ödünleşimdir; giriş ve şifre sıfırlamada bu bilgi sızdırılmaz.

## 9. Güvenlik ve tehdit modeli
| Tehdit | Önlem |
|---|---|
| Yetki yükseltme (kendini `admin` yapma) | İstemci rolü hiç göndermez; kural `role == 'user'` zorunlu kılar |
| Yarım hesap (kimlik var, profil yok) | §7.2 geri alma + e-posta küçük harf normalizasyonu |
| Zayıf şifre | Kayıtta 8+ karakter, harf+rakam zorunlu; güç göstergesi |
| Şifre sızıntısı | Şifre log/hata/SnackBar/analitiğe yazılmaz; `obscureText`, öneri kapalı |
| Çift kayıt (çift dokunma) | `busy` iken `_submit` ve provider istek atmaz |
| Ham hata gösterimi | Yalnızca §8 tablosu |

## 10. Erişilebilirlik
Hata bandı `liveRegion`; göz ikonu tooltip'li; şifre gücü `Semantics` etiketli; dokunma hedefleri ≥ 48 dp; metin ölçeği %200'e kadar taşmaz; odak sırası ad → e-posta → şifre → tekrar → kayıt → giriş.

## 11. Kenar durumlar
Ad yalnızca boşluk · ad "Ayşe Nur-Çelik O'Neil" geçerli, "Ali123" geçersiz · e-posta büyük harfle yazılırsa küçük harfle kaydedilir · e-posta 254 karakteri aşarsa reddedilir · şifrede baştaki/sondaki boşluk korunur · şifre değişince tekrar alanı yeniden doğrulanır · kayıt sürerken geri tuşu çalışmaz · profil yazılamazsa kimlik silinir · ağ yokken alanlar silinmez.

## 12. Diğer modüllerle ilişki
`LoginScreen` ("Kayıt ol" ile açar; geri dönünce giriş alanları korunur) · `AuthGate`/`HomeScreen` (başarıda açılır) · rol yönetimi (yöneticiler rol atar, kayıt etkilemez) · `firestore.rules` (değişmez).

## 13. Kodlama standartları
Dosya/sınıf adları İngilizce, metinler Türkçe · iş mantığı provider/servis/`validators.dart`'ta · controller ve `FocusNode` `dispose` · `async` boşlukta `mounted` · ortak bileşenler `lib/widgets/` · yeni paket **eklenmez** · `flutter analyze` sıfır uyarı.

## 14. Test planı
**Birim (`test/validators_test.dart`):**
V-1 `normalizeName` (kırp + boşluk topla) · V-2 `validateName` (kısa, sayılı, geçerli Türkçe ad) · V-3 `normalizeEmail` (kırp + küçük harf) · V-4 `validateNewPassword` (kısa, harfsiz, rakamsız, geçerli) · V-5 `passwordStrength` (zayıf/orta/güçlü örnekleri).

**Sağlayıcı (`test/auth_provider_test.dart`):**
P-8 `register` başarı → `true`, hata yok · P-9 `email-already-in-use` → `false`, Türkçe mesaj, `errorCode` kurulu · P-10 kayıt hataları giriş **deneme sayacını artırmaz** · P-11 `busy` iken ikinci `register` servise istek atmaz.

**Ekran (`test/register_screen_test.dart`, sahte provider):**
| No | Senaryo |
|---|---|
| R-1 | Boş gönder → 4 alan hatası, istek yok |
| R-2 | Geçersiz ad ("A", "Ali123") → uyarı |
| R-3 | Zayıf şifre ("abcdefgh") → "harf ve rakam" uyarısı |
| R-4 | Şifre tekrarı uyuşmuyor → uyarı, istek yok |
| R-5 | Geçerli gönderim → `register` bir kez; ad normalize, e-posta küçük harf+kırpık, şifre aynen |
| R-6 | `busy` → buton ve tüm alanlar devre dışı |
| R-7 | `email-already-in-use` → hata bandı, odak e-postada, şifreler korunur |
| R-8 | Şifre gücü göstergesi: boşken yok; "abc" Zayıf; "Abcdef12" Orta; "Abcdef12!xyz" Güçlü |
| R-9 | Klavye zinciri: ad "ileri" → e-posta odaklanır |
| R-10 | Göz ikonu **iki** şifre alanını birden gösterir/gizler |
| R-11 | Şifre değişince dolu tekrar alanı yeniden doğrulanır |
| R-12 | 320×568 taşma yok · R-13 yatay 640×360 taşma yok · R-14 ölçek 2.0 taşma yok · R-15 koyu tema çizilir |

**Elle test (cihazda, gerçek Firebase):** başarılı kayıt (Firestore'da `users/{uid}`, `role: user`, e-posta küçük harf) · **büyük harfli e-posta ile kayıt** · aynı e-postayla ikinci kayıt · uçak modunda kayıt · kayıt sırasında geri tuşu · kayıt sonrası çıkış ve yeniden giriş. *(Kimlik+profil geri alma mantığı Firebase emülatörü olmadan birim test edilemez; elle doğrulanır.)*

## 15. Kabul kriterleri
- [x] V-1…V-5, P-8…P-11, R-1…R-15 geçiyor (projede toplam 59 test)
- [x] `flutter analyze` temiz
- [x] Kayıtta rol yalnızca `user` (kodda sabit), e-posta küçük harf (serviste ve ekranda normalize)
- [x] Şifre hiçbir yere yazılmıyor (kodda log/print yok)
- [ ] Cihazda elle test yapıldı (özellikle büyük harfli e-posta ve geri alma)

---
## Süreç kaydı (PDD izlenebilirliği)
| Tarih | Olay |
|---|---|
| 2026-12-13 | Sürüm 1 yazıldı. Yazım sırasında **sapma bulundu:** kayıt e-postayı kullanıcının yazdığı hâliyle saklıyordu; Firebase küçük harfe çevirdiği için `firestore.rules` büyük harfli e-postada profil yazmayı reddeder ve yarım hesap oluşurdu. Normalizasyon ve geri alma şartnameye eklendi. Kod bu sürüme göre güncellenecek. |
| 2026-12-13 | Kod şartnameye göre yazıldı: `validators.dart` (normalizasyon, `validateNewPassword`, `passwordStrength`), `AuthService.register` (küçük harf e-posta + profil yazılamazsa kimliği silme), `AuthProvider.register` (`busy` koruması, `errorCode`), `RegisterScreen` yeniden yazıldı, ortak `ErrorBanner` ve `PasswordStrengthMeter` bileşenleri, `AuthGate` profil yazılırken yükleniyor gösterir. |
| 2026-12-13 | Testler: V-1…V-5, P-8…P-11, R-1…R-15. `flutter analyze` temiz, 59/59 test geçti. |
| – | **Bekleyen:** cihazda elle test (§14). **Test edilemeyen:** kimlik+profil geri alma (Firebase emülatörü gerekir). |

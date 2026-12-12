# PROMPT 02 – Giriş (Login) Ekranı

> **Bu doküman yapay zekâya verilen komutun kendisidir.** Kod yalnızca bu dokümandaki gereksinimlerden üretilir.
> Gereksinim değişirse önce bu doküman güncellenir, sonra kod.

| Alan | Değer |
|---|---|
| Modül | Kimlik doğrulama (`docs/06-authentication-authorization.md`) |
| Önceki adım | `docs/prompts/authentication.md` (altyapı: servis, provider, kayıt) |
| Ekran | `LoginScreen` – `lib/screens/auth/login_screen.dart` |
| Durum | Kod yazıldı, otomatik testler geçti; **cihazda elle test bekliyor** |

---

## 1. Rol ve bağlam (yapay zekâya verilen talimat)
Sen kıdemli bir Flutter/Dart geliştiricisisin. "Şehir Kayıp Eşya Takip" mobil uygulamasının **Giriş ekranını** geliştireceksin.
Uygulama Firebase Authentication (e-posta + şifre) ve Cloud Firestore kullanır; durum yönetimi `provider` ile yapılır.
Aşağıdaki gereksinimlerin dışına çıkma, belirtilmeyen bir şeyi kendi kararınla ekleme; belirsizlik varsa varsayımını kodun üstüne yorum olarak yaz.

## 2. Amaç ve kapsam
**Amaç:** Kayıtlı kullanıcının e-posta ve şifresiyle oturum açmasını sağlamak; şifresini unutana sıfırlama yolu sunmak.

**Kapsam içi**
- E-posta + şifre ile giriş
- Şifre göster/gizle
- "Şifremi unuttum" (şifre sıfırlama e-postası gönderme)
- Kayıt ekranına geçiş
- Yükleniyor, hata ve başarı durumları

**Kapsam dışı (yapma)**
- Google / sosyal medya girişi
- Telefon doğrulama, biyometrik giriş
- "Beni hatırla" seçeneği (Firebase oturumu zaten kalıcıdır)
- Rol seçimi (rol girişte seçilmez, `users/{uid}.role` alanından okunur)

## 3. Kullanılacak veri modelleri
- **Firebase Auth kullanıcısı** (`User`): giriş sonucu oluşur.
- **`AppUser`** (`lib/models/app_user.dart`): `users/{uid}` dokümanı – `uid`, `email`, `displayName`, `role`, `createdAt`.
- Bu ekran **yeni koleksiyon veya alan eklemez**, veri yazmaz. Yalnızca oturum açar.

## 4. Ekran tasarımı ve davranışı
**Düzen (yukarıdan aşağıya, ortalanmış, maksimum genişlik 420 dp):**
1. Logo (`assets/logo/logo.png`, yükseklik 120)
2. Başlık: "Kayıp Eşya Takip"
3. **E-posta** alanı – e-posta klavyesi, e-posta ikonu, `autofillHints: email`
4. **Şifre** alanı – gizli, göz ikonu ile göster/gizle, `autofillHints: password`, klavyede "Bitti" ile giriş gönderilir
5. Hata mesajı alanı (varsa, hata renginde)
6. **"Giriş yap"** butonu (dolu stil)
7. **"Şifremi unuttum"** metin butonu
8. **"Hesabın yok mu? Kayıt ol"** metin butonu

**Durumlar**
| Durum | Davranış |
|---|---|
| Normal | Tüm alanlar ve butonlar etkin |
| Yükleniyor | "Giriş yap" ve diğer butonlar devre dışı, butonda küçük dönen gösterge |
| Hata | Hata metni gösterilir; kullanıcı alanlara yazmaya başlayınca silinir |
| Başarılı | Ekran bir şey yapmaz; `AuthGate` oturumu algılayıp ana sayfayı açar |
| Şifre sıfırlama başarılı | `SnackBar`: "Şifre sıfırlama bağlantısı e-postana gönderildi." |

**Duyarlılık / erişilebilirlik:** İçerik kaydırılabilir olmalı (klavye açılınca taşma olmamalı), küçük ekranlarda ve yatay modda kullanılabilmeli. Butonlar en az 48 dp yüksekliğinde. Alanların `labelText`'i olmalı.

## 5. İş kuralları ve doğrulama
- E-posta boş olamaz ve `x@y.z` biçiminde olmalı → `validateEmail` (`lib/core/validators.dart`).
- Şifre boş olamaz, en az 6 karakter → `validatePassword`.
- Doğrulama hataları alanın altında, sunucu hataları form altında gösterilir.
- Önce istemci doğrulaması geçmeden Firebase'e istek **gönderilmez**.
- E-posta başındaki/sonundaki boşluk kırpılır, şifre **kırpılmaz**.
- "Şifremi unuttum": e-posta alanı geçerli değilse önce yalnızca o alan doğrulanır ve "Önce e-posta adresini yaz." uyarısı çıkar. Geçerliyse `sendPasswordResetEmail` çağrılır.
- **Güvenlik:** Hesap var/yok bilgisini sızdırma. Şifre sıfırlamada kullanıcı bulunamasa bile aynı başarı mesajı gösterilir. Girişte "e-posta yok" ile "şifre yanlış" ayrımı yapılmaz, ikisi de "E-posta veya şifre hatalı." der.
- Şifre log'a, hata mesajına, `print`/`debugPrint`'e **yazılmaz**.

## 6. Backend / API iletişimi
- Giriş: `FirebaseAuth.signInWithEmailAndPassword(email, password)`
- Şifre sıfırlama: `FirebaseAuth.sendPasswordResetEmail(email)`
- Ekran Firebase'e **doğrudan erişmez**. Katmanlar: `LoginScreen` → `AuthProvider` → `AuthService` → Firebase.
- `AuthService`'e `sendPasswordReset(String email)`, `AuthProvider`'a `Future<bool> sendPasswordReset(String email)` eklenir.
- Oturum değişimi `authStateChanges()` akışıyla `AuthProvider` üzerinden gelir.

## 7. Kimlik doğrulama ve yetkilendirme
- Bu ekran **herkese açıktır** (oturum açmamış kullanıcı için).
- Oturum açık kullanıcı bu ekranı görmez (`AuthGate` ana sayfaya yönlendirir).
- Giriş başarılı olunca rol `users/{uid}.role` alanından okunur; ekran rol bilgisiyle ilgilenmez.
- Firestore kuralları değişmez (`firestore.rules`).

## 8. Hata yönetimi (Türkçe mesajlar, `lib/core/auth_errors.dart`)
| Firebase kodu | Kullanıcıya gösterilen |
|---|---|
| `user-not-found`, `wrong-password`, `invalid-credential` | E-posta veya şifre hatalı. |
| `invalid-email` | Geçerli bir e-posta adresi girin. |
| `user-disabled` | Bu hesap devre dışı bırakılmış. |
| `too-many-requests` | Çok fazla deneme yapıldı. Lütfen biraz sonra tekrar deneyin. |
| `network-request-failed` | İnternet bağlantısı yok. Bağlantınızı kontrol edin. |
| `operation-not-allowed` | E-posta/şifre girişi Firebase'de etkin değil. |
| diğer | Beklenmeyen bir hata oluştu. Lütfen tekrar deneyin. |

Ham hata metinleri (`e.toString()`, `e.message`) kullanıcıya **gösterilmez**.

## 9. Diğer modüllerle ilişki
- **Kayıt ekranı** (`RegisterScreen`): "Kayıt ol" butonuyla açılır; kayıt başarılıysa `AuthGate` ana sayfaya geçer.
- **Ana sayfa** (`HomeScreen`): giriş başarılı olunca `AuthGate` tarafından gösterilir.
- **Rol yönetimi** (gelecek modül): bu ekranı etkilemez.

## 10. Kodlama standartları ve mimari kurallar
- Dosya ve sınıf adları İngilizce, kullanıcıya görünen **tüm metinler Türkçe**.
- `StatefulWidget` yalnızca form denetleyicileri ve göz ikonu durumu için; iş mantığı `AuthProvider`'da.
- `TextEditingController`'lar `dispose` edilir. `BuildContext` async boşlukta kullanılacaksa `mounted` kontrolü yapılır.
- Renk ve stil `Theme.of(context)`'ten gelir; sabit renk kodu yazılmaz.
- `flutter analyze` **sıfır uyarı** vermeli. Yeni paket ekleme.

## 11. Beklenen test senaryoları
**Birim testi:** `validateEmail`, `validatePassword` (mevcut, `test/validators_test.dart`).

**Widget testleri** (`test/login_screen_test.dart`, sahte `AuthProvider` ile, Firebase gerektirmez):
1. Boş alanlarla "Giriş yap" → doğrulama hataları görünür, `signIn` **çağrılmaz**.
2. Geçersiz e-posta ("abc") → "Geçerli bir e-posta girin." görünür.
3. Geçerli bilgiler → `signIn(email, password)` bir kez çağrılır; e-posta kırpılmış gelir.
4. `busy == true` → buton devre dışı ve dönen gösterge görünür.
5. `error != null` → hata metni görünür.
6. Göz ikonuna basınca şifre görünür/gizlenir.
7. "Şifremi unuttum", e-posta boşken → "Önce e-posta adresini yaz." görünür, istek atılmaz.
8. "Şifremi unuttum", geçerli e-postayla → `sendPasswordReset` çağrılır ve başarı mesajı görünür.

**Elle test (cihazda):** yanlış şifre, doğru giriş, internetsiz giriş, şifre sıfırlama e-postası gelmesi, uygulamayı kapatıp açınca oturumun korunması.

## 12. Kabul kriterleri
- [x] Tüm widget testleri ve birim testleri geçiyor (14/14)
- [x] `flutter analyze` temiz
- [x] Hesap var/yok bilgisi sızmıyor (girişte tek mesaj, şifre sıfırlamada `user-not-found` başarı sayılır)
- [x] Şifre hiçbir yere yazılmıyor (kodda log/print yok)
- [ ] Cihazda elle test yapıldı

---
## Süreç kaydı (PDD izlenebilirliği)
| Tarih | Olay |
|---|---|
| 2026-12-12 | Bu prompt dokümanı yazıldı. |
| 2026-12-12 | Doküman esas alınarak kod güncellendi: `AuthService.sendPasswordReset`, `AuthProvider.sendPasswordReset`, `LoginScreen` ("Şifremi unuttum", e-posta kırpma). |
| 2026-12-12 | `test/login_screen_test.dart` yazıldı (8 widget testi). `flutter analyze` temiz, 14/14 test geçti. |
| 2026-12-12 | Test sırasında bulunan sapma: e-posta kırpma yalnızca serviste yapılıyordu, dokümana göre ekrandan kırpılmış gitmeli; ekran düzeltildi, test sıkılaştırıldı. |
| – | **Bekleyen:** cihazda elle test (gerçek Firebase ile giriş, hatalı şifre, şifre sıfırlama e-postası). |

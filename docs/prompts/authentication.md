# Prompt: Kimlik Doğrulama (Adım 1)

## Amaç ve kapsam
E-posta/şifre ile kayıt, giriş, çıkış ve oturum yönetimi. Rol ataması ve Firestore kuralları **bu adımda yok** (bir sonraki adım).

## Veri
Koleksiyon `users/{uid}`: `uid`, `email`, `displayName`, `role` (varsayılan `user`), `createdAt`.
Kayıtta rol **her zaman** `user` yazılır; istemci başka rol gönderemez (kural sonraki adımda zorunlu kılınacak).

## Ekranlar
- `LoginScreen`: e-posta, şifre, "Giriş" butonu, kayıt ekranına bağlantı.
- `RegisterScreen`: ad soyad, e-posta, şifre, şifre tekrar.
- `HomeScreen` (geçici): kullanıcı adı, rolü ve çıkış butonu.
- Her ekranda loading ve hata durumu gösterilir.

## İş kuralları ve validasyon
- E-posta geçerli formatta olmalı. Şifre en az 6 karakter. Şifre tekrarı eşleşmeli. Ad boş olamaz.
- Firebase hata kodları (`user-not-found`, `wrong-password`, `invalid-credential`, `email-already-in-use`, `weak-password`, `network-request-failed`) Türkçe mesaja çevrilir.
- Oturum açılmamışsa kullanıcı **misafir** olarak uygulamaya girer (izleyici deneyimi); Login/Register isteğe bağlı açılır (`AuthGate`, `guest-access.md`). *(2026-12-20'ye dek: yalnızca Login/Register görünürdü.)*

## Mimari kurallar
`AuthService` (Firebase) → `AuthProvider` (durum) → ekranlar. Ekranlar `FirebaseAuth` çağırmaz.

## Beklenen testler
- Geçersiz e-posta/kısa şifre formda reddedilir.
- Kayıt sonrası `users/{uid}` dokümanı `role: user` ile oluşur.
- Çıkış yapınca Login ekranına dönülür; uygulama yeniden açılınca oturum korunur.

## Durum
Kod yazıldı, analiz ve birim testleri geçti; cihazda test edilmedi.
Güvenlik kuralları: `firestore.rules` (bkz. `06-authentication-authorization.md`), projeye yayınlandı.

> Giriş ekranının ayrıntılı gereksinimleri: `docs/prompts/login-screen.md`.
> Kayıt ekranının ayrıntılı gereksinimleri: `docs/prompts/register-screen.md`.

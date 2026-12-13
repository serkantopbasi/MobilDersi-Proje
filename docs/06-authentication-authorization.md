# 06 – Kimlik Doğrulama ve Yetkilendirme

## Kimlik doğrulama
- Firebase Authentication, yalnızca e-posta + şifre. Google/sosyal giriş **kapsam dışı**.
- Oturum Firebase tarafından saklanır; uygulama yeniden açılınca korunur. `AuthGate` oturuma göre Login veya Home gösterir.
- Kod: `lib/services/auth_service.dart`, `lib/providers/auth_provider.dart`, `lib/screens/auth/`.

- Kayıt: ad, e-posta, şifre; **e-posta küçük harfe çevrilir**, şifre en az 8 karakter + harf + rakam, profil yazılamazsa kimlik silinir. Ayrıntı: `docs/prompts/register-screen.md`.
- Şifre sıfırlama: `sendPasswordResetEmail`. Hesap var/yok bilgisi sızdırılmaz. Ayrıntı: `docs/prompts/login-screen.md`.

## Roller
| Rol | Atama |
|---|---|
| `admin` | Yalnızca mevcut bir yönetici atar |
| `moderator` | Yalnızca yönetici atar |
| `user` | Kayıtta otomatik |
| `viewer` | Girişsiz/salt okunur (ve bilinmeyen rol değerleri için güvenli varsayılan) |

İstemci tarafında `UserRole.fromString` bilinmeyen değeri `viewer` yapar (en düşük yetki).

## Yetkilendirme kuralı: backend'de zorunlu
Kaynak: `firestore.rules`. Arayüzde buton gizlemek tek başına yetki sayılmaz.

### `users/{uid}`
| İşlem | Kim | Koşul |
|---|---|---|
| read | kendisi, moderatör, yönetici | — |
| create | yalnızca kendisi | alanlar yalnızca `email, displayName, role, createdAt`; `role == 'user'`; `email` token e-postasıyla aynı |
| update | yönetici (her şeyi); kullanıcı (kendi profilini) | kullanıcı yalnızca `displayName` alanını değiştirebilir (rol, e-posta, tarih değişmez) |
| delete | yönetici | — |

Diğer tüm koleksiyonlar varsayılan olarak **kapalı** (`allow read, write: if false`). Yeni koleksiyon eklendikçe kural bu dosyaya ve bu tabloya eklenir.

## Bilinen sınırlar / yapılacaklar
- Kurallar yazıldı, doğrulandı ve Firebase projesine **yayınlandı** (2026-12-09); emülatörle test edilmedi.
- Rol atama ekranı (yönetici) henüz yok. Şimdilik ilk yönetici Firebase konsolundan elle atanır.
- E-posta doğrulama henüz yok. (Şifre sıfırlama eklendi, cihazda denenmedi.)

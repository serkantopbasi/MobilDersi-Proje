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

### Referans veriler (`categories`, `districts`, `neighborhoods`, `drop_off_points`) — *yayında (2026-12-17)*
| İşlem | Kim | Koşul |
|---|---|---|
| read | giriş yapmış herkes | — |
| create/update | `categories`, `districts`, `neighborhoods`: yalnız **admin**; `drop_off_points`: **moderatör veya admin** | engellenmemiş (`isBlocked != true`) + alan/tip/uzunluk doğrulaması; ilçe referansı `exists()` ile |
| delete | **kimse** | pasifleştirme kullanılır |

### İlanlar (`items`) — *kural dosyada, YAYINDA DEĞİL*
| İşlem | Kim | Koşul |
|---|---|---|
| read | giriş yapmış | `active` **veya** kendi ilanı **veya** moderatör/admin |
| create | user, moderator, admin (viewer **hayır**), engelsiz | `createdBy == uid`, `status == pending`, `reportCount == 0`, sunucu zamanı, alan/tip/uzunluk, aktif kategori ve ilçe, tarih aralığı |
| update (sahibi düzenler) | sahibi | `pending/rejected → pending`; yalnız içerik alanları; `type`, `createdBy`, `createdAt`, `reportCount` değişmez |
| update (sahibi kapatır) | sahibi | `active → closed`, yalnız `status, updatedAt` |
| update (onay/ret) | moderatör, admin | `pending → active` (+`expiresAt`, `reviewedBy`) veya `pending → rejected` (+gerekçe 3–300, `reviewedBy`) |
| delete | sahibi | yalnız `pending/rejected` |

Diğer tüm koleksiyonlar varsayılan olarak **kapalı** (`allow read, write: if false`). Yeni koleksiyon eklendikçe kural bu dosyaya ve bu tabloya eklenir.

## Bilinen sınırlar / yapılacaklar
- `users` kuralları yayınlandı (2026-12-09); referans veri kuralları da 2026-12-17'de yayınlandı (canlı kural geri okunup doğrulandı); hiçbiri emülatörle veya Rules Playground'da test edilmedi.
- `isBlocked` kontrolü yalnız referans veri yazmalarında uygulanıyor; `users` kurallarında ve ileride gelecek koleksiyonlarda eklenecek.
- Rol atama ekranı (yönetici) henüz yok. Şimdilik ilk yönetici Firebase konsolundan elle atanır.
- E-posta doğrulama henüz yok. (Şifre sıfırlama eklendi, cihazda denenmedi.)

# 06 – Kimlik Doğrulama ve Yetkilendirme

## Kimlik doğrulama
- Firebase Authentication, yalnızca e-posta + şifre. Google/sosyal giriş **kapsam dışı**.
- Oturum Firebase tarafından saklanır; uygulama yeniden açılınca korunur. `AuthGate` oturum varsa kabuğu (rolüne göre), **oturum yoksa misafir kabuğunu** (izleyici deneyimi) gösterir; Login yalnızca kullanıcı isteyince açılır (`prompts/guest-access.md`).
- Kod: `lib/services/auth_service.dart`, `lib/providers/auth_provider.dart`, `lib/screens/auth/`.

- Kayıt: ad, e-posta, şifre; **e-posta küçük harfe çevrilir**, şifre en az 8 karakter + harf + rakam, profil yazılamazsa kimlik silinir. Ayrıntı: `docs/prompts/register-screen.md`.
- Şifre sıfırlama: `sendPasswordResetEmail`. Hesap var/yok bilgisi sızdırılmaz. Ayrıntı: `docs/prompts/login-screen.md`.

## Roller
| Rol | Atama |
|---|---|
| `admin` | Yalnızca mevcut bir yönetici atar |
| `moderator` | Yalnızca yönetici atar |
| `user` | Kayıtta otomatik |
| `viewer` | Salt okunur (ve bilinmeyen rol değerleri için güvenli varsayılan) |
| *misafir* (rol değil) | Oturumsuz ziyaretçi: `viewer` ekranlarını görür, yalnız herkese açık verileri (referans veriler + `active` ilanlar) okur, hiçbir şey yazamaz |

İstemci tarafında `UserRole.fromString` bilinmeyen değeri `viewer` yapar (en düşük yetki).

## Yetkilendirme kuralı: backend'de zorunlu
Kaynak: `firestore.rules`. Arayüzde buton gizlemek tek başına yetki sayılmaz.

### `users/{uid}`
| İşlem | Kim | Koşul |
|---|---|---|
| read | kendisi, moderatör, yönetici | — |
| create | yalnızca kendisi | alanlar yalnızca `email, displayName, role, createdAt`; `role == 'user'`; `email` token e-postasıyla aynı |
| update | yönetici (başkasının `role`, `isBlocked`); kullanıcı (kendi `displayName`, `phone`, `phoneVisible`, `districtId`; `viewer` hariç) | engelsiz; yönetici kendi rolünü/engelini değiştiremez |
| delete | yönetici | kendisi hariç |

Yönetim koleksiyonları (`audit_logs`, `app_settings`, `role_permissions`): `docs/modules/admin.md`.
`audit_logs`: okuma moderatör ve admin; oluşturma yalnız kendi adına (moderatör: ilan/şikayet/talep/eşleşme/teslim/teslim noktası eylemleri, admin: ayrıca yönetim ve tanım eylemleri); güncelleme/silme yok. *Moderatör yazımı 2026-12-25'te eklendi ve yayınlandı; emülatörde ve canlıda denenmedi.*

### Referans veriler (`categories`, `districts`, `neighborhoods`, `drop_off_points`) — *yayında (2026-12-17)*
| İşlem | Kim | Koşul |
|---|---|---|
| read | **herkes (misafir dahil)** — 2026-12-20'de açıldı ve **yayınlandı** | — |
| create/update | `categories`, `districts`, `neighborhoods`: yalnız **admin**; `drop_off_points`: **moderatör veya admin** | engellenmemiş (`isBlocked != true`) + alan/tip/uzunluk doğrulaması; ilçe referansı `exists()` ile |
| delete | **kimse** | pasifleştirme kullanılır |

### İlanlar (`items`) — *kural dosyada, YAYINDA DEĞİL*
| İşlem | Kim | Koşul |
|---|---|---|
| read | **herkes** yalnız `active` ilan; girişli sahibi kendi ilanını, moderatör/admin hepsini | `status == active` **veya** (girişli ve kendi ilanı/moderatör/admin) — 2026-12-20'de güncellendi ve **yayınlandı** |
| create | user, moderator, admin (viewer **hayır**), engelsiz | `createdBy == uid`, `status == pending`, `reportCount == 0`, sunucu zamanı, alan/tip/uzunluk, aktif kategori ve ilçe, tarih aralığı |
| update (sahibi düzenler) | sahibi | `pending/rejected → pending`; yalnız içerik alanları; `type`, `createdBy`, `createdAt`, `reportCount` değişmez |
| update (sahibi kapatır) | sahibi | `active → closed`, yalnız `status, updatedAt` |
| update (sahibi yeniden yayınlar) | sahibi | süresi dolmuş `active → pending`, yalnız `status, updatedAt` (2026-12-25, yayınlandı) |
| update (onay/ret) | moderatör, admin | `pending → active` (+`expiresAt`, `reviewedBy`) veya `pending → rejected` (+gerekçe 3–300, `reviewedBy`); `active → removed` (+gerekçe 3–300, `reviewedBy`) |
| delete | sahibi | yalnız `pending/rejected` |

Diğer tüm koleksiyonlar varsayılan olarak **kapalı** (`allow read, write: if false`). Yeni koleksiyon eklendikçe kural bu dosyaya ve bu tabloya eklenir.

### Teslimde telefon (`handovers/{id}/contacts/{uid}`)
Yazma: yalnız kendisi, katılımcı, açık teslim, profil izni açık ve numara profildekiyle aynı. Okuma: kendisi; karşı taraf yalnız teslim açık ve izin sürerken. Ayrıntı: `modules/profile-settings.md` §4. *2026-12-25'te yayınlandı; emülatörde ve canlıda denenmedi.*

## Bilinen sınırlar / yapılacaklar
- Kurallar `mobilders-app`'e yayınlandı; yerel emülatörde `test_rules/rules_test.py` ile sınanır (`test-rules.md`).
- `isBlocked` kontrolü yazma kurallarında `notBlocked()` ile uygulanır.
- Rol atama Yönetim → Kullanıcılar ekranındadır; ilk yönetici Firebase konsolundan elle atanır.
- E-posta doğrulama henüz yok. (Şifre sıfırlama eklendi, cihazda denenmedi.)

> **Misafir erişimi (2026-12-20):** referans veri ve `active` ilan okuması girişsiz açıldı (`prompts/guest-access.md` §3). `users`, `claims`, `matches`, `handovers` ve varsayılan "hepsi kapalı" kuralı değişmedi. Kural dosyası `mobilders-app` projesine **yayınlandı** (`firebase deploy --only firestore:rules`; derleme hatasız). Emülatör/Rules Playground testi yapılmadı; canlı doğrulama için misafir listesinin cihazda denenmesi gerekir.
### Sohbet şikayeti (`chat_reports`, `modules/moderation.md` §6)
| İşlem | Kim | Koşul |
|---|---|---|
| create | katılımcı, engelsiz | kimlik `{claimId}_{uid}`; aynı işlemde `conversations.reported = true` |
| get | kendi kimliği, moderatör, admin | |
| list | moderatör, admin | |
| update | moderatör, admin (katılımcı değilse) | `open → closed` |
| `conversations` ve `messages` okuma | moderatör, admin | yalnız `reported == true` iken |

### Konum verisinin saklanması (`modules/privacy.md`)
| İşlem | Kim |
|---|---|
| Karşı tarafın canlı konumunu okuma | katılımcı; yalnız teslim `scheduled` ve süre dolmamışken |
| Canlı konum belgesini silme | sahibi her zaman · karşı taraf süre dolunca · moderatör/yönetici (okuyamaz) |
| İlan konumunu silme | ilanı yayından kaldıran işlemle birlikte (sahip kapatır, moderatör kapatır/kaldırır) |

### Aşama 16–20 izinleri
| İşlem | Kim |
|---|---|
| Kendi profilini silme | `user`/`viewer`, engelsiz |
| Yayında olmayan ilanının fotoğrafını silme | ilan sahibi |
| Bildirim durumunu silme, kayıtlı arama okuma/yazma/silme | yalnız sahibi |
| Teslim kodu okuma ve bir kez oluşturma | yalnız eşyanın sahibi (talep eden) |
| Doğrudan teslimde bulanın onayı | yalnız doğru kodla |

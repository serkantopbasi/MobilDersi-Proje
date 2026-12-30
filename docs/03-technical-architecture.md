# 03 – Teknik Mimari

> Durum: **Taslak v1 (2026-12-17)** – onay bekliyor. İlgili: `02` (gereksinim), `04` (veri), `05` (ekranlar), `06` (kimlik/yetki).

## 1. Teknoloji yığını
| Katman | Seçim | Gerekçe |
|---|---|---|
| UI | Flutter 3.44 / Dart, Material 3; yalnız `tr_TR` yerelleştirmesi (`flutter_localizations`) | Hoca şartı; tek kod tabanı |
| Durum yönetimi | `provider` (`ChangeNotifier`) | Basit, test edilebilir; küçük ekip |
| Yönlendirme | İlk aşama: `AuthGate` + rol bazlı `NavigationBar` kabuğu; ihtiyaç doğarsa `go_router` | Derin bağlantı henüz gerekmiyor; gereksiz bağımlılık yok (ADR A-8) |
| Kimlik | Firebase Auth (e-posta/şifre) | Hoca şartı; yalnız bu yöntem |
| Veri | Cloud Firestore (`eur3`) | ≥15 koleksiyon şartı, gerçek zamanlı akış |
| Dosya (opsiyonel) | Firebase Storage | Yalnız K-1 onaylanırsa |
| Test | `flutter_test`, sahte servis/depo sınıfları | Firebase'siz hızlı test |

## 2. Katmanlı yapı
```
Ekran (screens/)  ──▶  Provider (providers/)  ──▶  Repository (repositories/)  ──▶  Firestore / Auth
   widgets            durum + iş kuralı           tek kaynak: sorgu, dönüşüm        (SDK)
                       (doğrulama, geçiş)          model ⇄ Map
```
| Katman | Sorumluluk | Yapmaması gereken |
|---|---|---|
| `screens/`, `widgets/` | Görünüm, kullanıcı girdisi, `Consumer` ile dinleme | Firestore'a doğrudan erişim, iş kuralı |
| `providers/` | Ekran durumu (yükleniyor/hata/veri), iş kuralı kontrolleri, kullanıcıya hata çevirisi | SDK çağrısı, widget bilgisi |
| `repositories/` | Firestore/Auth çağrıları, `Map ⇄ Model` dönüşümü, batch/transaction | UI'a özel durum |
| `models/` | Değişmez veri sınıfları, `fromMap/toMap`, enum | Servis çağrısı |
| `core/` | Tema, doğrulayıcılar, hata çevirisi, sabitler, `Result` türü | Özellik mantığı |

**Bugünkü durum:** `services/auth_service.dart` depo rolündedir; yeni modüllerde `repositories/` kullanılacak, `AuthService` tutarlılık için adı korunur (yeniden adlandırma ayrı iş).

## 3. Klasör yapısı (hedef)
```
lib/
  main.dart            app.dart (MaterialApp.router)
  core/                app_theme, validators, auth_errors, router, constants
  models/              app_user, item, claim, handover, ...
  repositories/        item_repository, claim_repository, ...
  providers/           auth_provider, item_list_provider, ...
  screens/<modül>/     auth, home, items, claims, moderation, admin, ...
  widgets/             ortak bileşenler (05 §5)
test/                  lib/ ile aynı yapı + helpers/ (sahteler)
docs/                  01..06, modules/, prompts/
```

## 4. Veri erişim desenleri
- **Okuma:** liste = `snapshots()` (gerçek zamanlı) + `limit(20)` ve sayfalama; tek kayıt = `snapshots()` ya da `get()`.
- **Yazma:** tek belge `set/update`; **çok belgeli işlem = `WriteBatch` / `runTransaction`** (ör. talep onayı: talep + ilan durumu + bildirim + audit log birlikte).
- **Zaman:** her zaman `FieldValue.serverTimestamp()`.
- **Hata:** repository `FirebaseException`'ı fırlatır; provider **kullanıcı dostu Türkçe mesaja** çevirir (`core/` içindeki tek hata haritası, bkz. `auth_errors.dart` deseni). `permission-denied` genel mesajla gösterilir, ayrıntı sızdırılmaz.
- **Çevrimdışı:** Firestore çevrimdışı yazmayı hata vermeden sıraya aldığı için her kullanıcı yazmasından önce sunucu yoklanır (`core/connection_guard.dart`, `whenOnline`; `app_settings/global` sunucudan okunur, 8 sn). Yanıt yoksa yazma **hiç başlatılmaz**, "İnternet bağlantısı yok" gösterilir.
  - Yoklamasız (arka plan kaydı, sıraya girmesi zararsız): okundu bilgisi (bildirim, sohbet), eşleşme önerisi, canlı konum güncellemesi ve durdurması.
  - Sınırlar: yazma başına 1 ek okuma; bağlantı yoklama ile yazma arasında koparsa yazma yine sıraya girer.

## 5. Kimlik ve yetki mimarisi
| Katman | Görev | Kimin kontrolünde |
|---|---|---|
| **`firestore.rules`** | **Gerçek yetki.** Rol, sahiplik, durum geçişi, alan kısıtı, referans varlığı | Backend (atlatılamaz) |
| `role_permissions` belgesi | Menü/ekran görünürlüğü | UI (yalnız deneyim) |
| `go_router.redirect` + `RoleGuard` | Yetkisiz ekranı gizleme/yönlendirme | UI (yalnız deneyim) |

Kural: **UI'daki gizleme asla tek koruma değildir.** Her yeni koleksiyonda önce kural yazılır, kural testi (emülatörle ya da elle kontrol listesiyle) yapılır, sonra ekran kodlanır. Rol kontrolü kurallarda `get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role` ile yapılır (her istek 1 ek okuma; bilinçli maliyet).

## 6. Mimari kararlar kaydı (ADR)
| No | Karar | Gerekçe | Sonuç / Sınır |
|---|---|---|---|
| A-1 | `provider` (Riverpod/Bloc değil) | Kapsam küçük, öğrenme maliyeti düşük | Büyürse `ChangeNotifier` sayısı artar; her modülde ayrı provider |
| A-2 | Cloud Functions **kullanılmaz** | Faturalandırma kapalı (Blaze gerekir) | Eşleşme/süre dolumu/sayaç **istemcide**; bütünlük kurallar + batch ile korunur. Arka plan işi yok; süre dolumu ilan okunurken hesaplanır (`expiresAt < now` ise "Süresi doldu" gösterilir, moderatör ekranı kalıcı yazar) |
| A-3 | Push bildirim ilk sürümde yok | FCM gönderimi sunucu ister | Uygulama içi `notifications` koleksiyonu |
| A-4 | Bileşik anahtarlı belge kimlikleri (`itemId_claimantId`) | Tekilliği kural düzeyinde garanti eder | Sorgu için alanlar ayrıca tutulur |
| A-5 | Denormalize ad alanları (`categoryName`) | Liste başına ek okuma yok | Tanım adı değişirse toplu güncelleme gerekir |
| A-6 | İş kayıtları silinmez (`status`) | Denetim izi, hocaya gösterilebilirlik | Koleksiyonlar büyür; sayfalama zorunlu |
| A-7 | Tek şehir (Malatya) | Kapsam | `districts` yönetici girişli |
| A-8 | `go_router` ertelendi; kabuk `NavigationBar` (yüzen `_FloatingNavBar` ile sarılı) + `IndexedStack` | Derin bağlantı/URL yok, 5 sekmeli uygulama için fazla | Bildirimden ekrana gitme (derin yönlendirme) gerekirse `go_router` o modülde eklenir |
| A-9 | Rol→ekran eşlemesi önce **Dart sabiti** (`RoleAccess`), sonra Firestore `role_permissions` | Rules/ tohum veri olmadan da çalışsın; kaynak arayüzü (`RoleAccessSource`) sayesinde değiştirilebilir | Menü Firestore'dan gelene kadar yönetici ekranı (S-27) yok |
| A-10 | Dosya (foto/ses) depolama bir `MediaStore` arayüzü arkasında | Storage açılmadı; Firestore base64 kullanılıyor | `StorageMediaStore` veya `InlineMediaStore` (Firestore base64) sonradan seçilir, ekran kodu değişmez |

## 7. Güvenlik ve gizlilik
- **Gizli dosyalar repoya girmez:** `google-services.json`, `GoogleService-Info.plist`, `firebase_options.dart`, `.env*`, keystore (`.gitignore`'da). Repo **herkese açık**. Commit öncesi tarama yapılır.
- Kişisel veri asgari: telefon isteğe bağlı ve varsayılan gizli; kayıp ilan metninde kimlik/IBAN uyarısı (KVKK gözetimi).
- Aydınlatma metni uygulama içindedir; konum verisi olaya bağlı silinir (zamanlanmış sunucu işi yok). Ayrıntı: `modules/privacy.md`.
- Parola/e-posta günlüklere ve `audit_logs.before/after` alanına yazılmaz.
- Brute-force: istemci tarafı kilit (5 hata/30 sn) **yalnızca deneyim**; asıl koruma Firebase Auth'un kendi sınırlamasıdır.
- Firestore kuralı varsayılan **tümünü reddet**; her koleksiyon için açıkça izin yazılır.

## 8. Test stratejisi
| Seviye | Ne | Araç |
|---|---|---|
| Birim | Doğrulayıcılar, model `fromMap`, iş kuralı hesapları (eşleşme puanı, geçiş tablosu) | `flutter_test` |
| Provider | Durum geçişleri, hata çevirisi (sahte repository) | `flutter_test` |
| Widget | 4 durum (yükleniyor/boş/hata/dolu), rol görünürlüğü, form doğrulama | `flutter_test` |
| Kural | Rol × işlem matrisi (`02` §4) | Emülatörde otomatik: `test_rules/rules_test.py` (`test-rules.md`) |
| Cihaz | Gerçek Firebase ile uçtan uca akış | Elle (her modül dokümanında kontrol listesi) |
Dürüstlük ilkesi: doğrulanmayan her şey ilgili modül dokümanında "doğrulanmadı" diye işaretlenir.

## 9. Kod standartları
- `flutter analyze` **sıfır uyarı**; `analysis_options.yaml` (`flutter_lints`) esas.
- Dosya adı `snake_case.dart`; sınıf `PascalCase`; özel üyeler `_` ile.
- UI metinleri Türkçe sabitleri ilgili ekranın başında ya da `core/` içinde; sihirli sayı yok (`AppSpacing`, ayarlar sabitleri).
- Her genel sınıfa/metoda kısa **Türkçe** `///` açıklaması; "ne" değil "neden" yazılır.
- `BuildContext` async boşluktan sonra `mounted` kontrolüyle kullanılır.
- Bir PR/commit = bir modül adımı; mesajı Türkçe, modül ve prompt dosyasını anar.

## 10. PDD süreci (her modül için)
1. `docs/modules/<modül>.md` – kapsam, ekranlar, veri, kurallar, hata durumları, ilişkiler, test senaryoları.
2. `docs/prompts/<modül>.md` – **verilen komut(lar)** ve üretilen çıktının özeti.
3. Kural → repository → provider → ekran → test sırasıyla kod.
4. Dokümanın "Durum" ve "Süreç kaydı" bölümü, **testlerde bulunan hatalar dahil**, dürüstçe güncellenir.

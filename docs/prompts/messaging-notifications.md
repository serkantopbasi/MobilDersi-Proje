# Prompt: messaging-notifications

## İstek (2026-12-23)
Kullanıcı: "Mesajlaşmaya başla" (adım adım ilerleme, PDD güncel).

## M-1 komutu
`docs/modules/messaging-notifications.md` §2–5'e göre: model → `ChatRepository` → `MessagesProvider` + `MessagesScope` → `firestore.rules` → `ConversationsScreen`, `ChatScreen`, girişler → testler. Yeni paket yok. Kurallar yalnız derlenir; yayın ayrı onayla.

## Süreç kaydı
| Tarih | Kayıt |
|---|---|
| 2026-12-23 | Modül dokümanı ve M-1 komutu yazıldı; kod bundan sonra. |
| 2026-12-23 | **M-1 kodu:** `message_models`, `ChatRepository`, `MessagesProvider`, `MessagesScope`, `ConversationsScreen`, `ChatScreen`; girişler: onaylı talep kartında "Mesaj", Profil ve Bildirimler'de "Mesajlar". `firestore.rules`: `conversations` + `messages`. Yeni paket yok. |
| 2026-12-23 | **M-1 test:** `test/messaging_test.dart` (MS-1…MS-11, 16 test); paketin tamamı geçti. Kurallar `--dry-run` ile derlendi; **yayınlanmadı, emülatörde denenmedi, cihazda denenmedi.** |
| 2026-12-23 | **Sapmalar:** (1) `readBy` yerine konuşmada `readAt.{uid}`; `isArchived` yok (salt okunur durum talep/teslimden türetilir). (2) Konuşma ilk mesajla oluşur; liste henüz yüklenmeden gönderilirse istek reddedilebilir, "Yeniden dene" ile gider. (3) Hassas veri (telefon/IBAN/kimlik) denetimi yalnız istemcide; kurallar metin içeriğini denetlemez. |
| 2026-12-23 | **Yayınlandı:** kullanıcı onayıyla `firebase deploy --only firestore:rules --project mobilders-app` başarılı. Canlıda iki hesapla deneme yapılmadı. |
| 2026-12-23 | Kullanıcı: "M-2 bildirimler". Şartname modül dokümanı §7'ye yazıldı (türetilmiş bildirim, `notification_state`). |
| 2026-12-23 | **M-2 kodu:** `app_notification` (üretim), `NotificationRepository/Provider`, `NotificationsScreen`, alt çubukta okunmamış rozeti, `notification_state` kuralı. `ComingSoonScreen` ve testleri (U-28…U-31) kaldırıldı. |
| 2026-12-23 | **M-2 test:** `test/notifications_test.dart` (MS-20…MS-24); tüm testler geçti. Test bulgusu: oturumsuz kabukta yükleniyor göstergesi sonsuza dek dönüyordu → yalnız akış açıkken gösterilir. Kural `--dry-run` ile derlendi, **yayınlanmadı**; cihazda denenmedi. |
| 2026-12-23 | **M-2 kuralı yayınlandı:** kullanıcı onayıyla `firebase deploy --only firestore:rules --project mobilders-app` başarılı (`notification_state`). Canlıda denenmedi. |
| 2026-12-23 | Kullanıcı: "M-3 sesli mesaj" (paket ve mikrofon izni onayı). Şartname §8 yazıldı. |
| 2026-12-23 | **M-3 kodu:** `record` 7.2 + `audioplayers` 6.8, Android/iOS mikrofon izni, `voice_service`, `voice_widgets`, sohbette basılı tut kayıt ve oynatma, `sendVoice`, kuralda `validMessageContent`. |
| 2026-12-23 | **M-3 test:** `test/voice_message_test.dart` (MS-30…MS-36, sahte kaydedici/çalıcı); tüm testler geçti. Gerçek kayıt ve çalma **hiçbir cihazda denenmedi**. Kural `--dry-run` ile derlendi, **yayınlanmadı**. |
| 2026-12-23 | **Sapmalar/riskler:** ses içeriği hassas veri için denetlenemez; moderatör erişimi henüz yok (uyarı metni ileriye dönük); sohbet açılınca tüm sesler belgelerle birlikte indirilir. |
| 2026-12-23 | Kullanıcı: "mesajlaşma sayfası çok profesyonel olmalı, main_app DM tasarımını kullanabilirsin". Şartname modül dokümanı §9. |
| 2026-12-23 | **Tasarım kodu:** `screens/messages/` (`chat_style`, `chat_bubble`, `chat_screen`, `conversations_screen`), ses balonunda dalga çubukları. main_app'ten yalnız tasarım dili uyarlandı; kod/paket alınmadı (yanıtlama, tepki, ek menüsü, "yazıyor" kapsam dışı). |
| 2026-12-23 | **Test:** `test/chat_design_test.dart` (MS-40…MS-45); MS-7 okundu durumu artık ikon etiketinden denetleniyor. Testin bulduğu hata: ×2 yazıda listede saat taşıyordu → esnek yapıldı. Tüm testler geçti (585). **Cihazda gözle denenmedi.** |
| 2026-12-23 | **M-3 kuralı yayınlandı:** kullanıcı onayıyla (`validMessageContent`); canlıda sesli mesaj denenmedi. |
| 2026-12-23 | **iOS simülatör derlemesi başarılı** (`record`, `audioplayers` dahil); uygulama çalıştırılıp denenmedi. |

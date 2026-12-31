# Modül 04 – İlanlar (`items`)

> Durum (2026-12-28): **Kodlandı; kurallar ve indeksler yayında. Kural testi ve simülatör senaryoları geçti; gerçek cihazda denenmedi.** Ayrıntılı prompt: [`docs/prompts/items.md`](../prompts/items.md).
> Kaynaklar: `02` §3 (US-10…15), §5.1–5.2 · `04` §3.7 · `05` S-06, S-07, S-10, S-11, S-21.

## Amaç ve kapsam
Kayıp ve bulunan eşya **ilanlarının** verilmesi, onaydan geçerek yayınlanması, aranması ve yönetilmesi. Onay/ret kuyruğu (S-21) bu modüldedir, çünkü onay olmadan hiçbir ilan yayına giremez.
Kapsam dışı: fotoğraf (`photoCount` hep 0), talep/eşleşme/teslim, şikayet, `audit_logs`, push (favori ve sayfalama aşağıda eklendi).

## Veri ve yetki özeti
| İşlem | Kim |
|---|---|
| Oku | giriş yapmış: yayındaki (`active`) ilanlar; kendi ilanları; moderatör/admin hepsini |
| Oluştur | `user`, `moderator`, `admin` (viewer **hayır**); her zaman `pending` |
| Düzenle | sahibi, yalnız `pending`/`rejected`; kaydedince yeniden `pending` |
| Kapat | sahibi, yalnız `active → closed` |
| Onayla / reddet | moderatör, admin; `pending → active / rejected` (ret gerekçesi 3–300) |
| Sil | sahibi, yalnız `pending`/`rejected` |
Engellenmiş hesap yazamaz. Dizinler: `(status, createdAt↓)` ve `(createdBy, createdAt↓)`.

## Ekranlar
S-06 İlanlar (Kayıp/Bulunan sekmeleri, arama, filtre) · S-07 İlan detayı (rol × durum eylemleri) · S-10 İlan ver/düzenle · S-11 İlanlarım · S-21 Moderasyon (onay kuyruğu). Ana sayfaya "İlanlarım" kartı, yönetim ekranına "Onay bekleyen ilanlar" kartı eklendi.

## Önemli kurallar
Başlık 3–80, açıklama 10–1000 · tarih gelecekte olamaz, en çok 1 yıl öncesi · kategori ve ilçe aktif olmalı · **hassas veri** (T.C. kimlik, kart, IBAN, telefon) reddedilir · en çok **5 onay bekleyen** ilan · geçerlilik **60 gün**, süresi geçen yayın listede **gizlenir** (kalıcı `expired` yazımı sonraki modül) · anahtar kelimeler başlık+açıklamadan türetilir.

## Tarih aralığı filtresi (US-14, 2026-12-25)
- **Neye göre:** ilanın **olay tarihi** (`eventDate`: kaybolma/bulunma), yayın tarihine göre değil.
- **Aralık:** başlangıç ve bitiş günü **dahil**; tek gün seçilebilir; en çok 2 yıl geriye, bugünden ileri seçilemez.
- **Birlikte çalışır:** tür sekmesi, kategori, ilçe, arama ve Yakınlık ile; filtre rozetinde bir filtre sayılır; çip olarak gösterilir ve silinebilir. "Temizle" ve oturum değişimi sıfırlar, "Yeniden dene" korur.
- **Yer:** süzme istemcide; veri, kural ve dizin değişmez.
- **Dil:** takvim Türkçe görünsün diye uygulamaya `tr_TR` yerelleştirmesi eklendi (`flutter_localizations`, SDK paketi). Formdaki olay tarihi seçici de Türkçe olur.
- **Test:** DF-T1 sağlayıcı sınır günleri · DF-T2 diğer filtrelerle birlikte, sayaç, temizleme, yeniden dene · DF-T3 alt sayfadan seçme, çip ve kaldırma · DF-T4 küçük ekran ×2 taşma yok.
- **Çalıştırıldı (2026-12-25):** `test/items_date_filter_test.dart` (DF-T1…T4); tüm paket 634 test geçti, `flutter analyze` uyarısız. **Cihazda denenmedi** (Türkçe takvim dahil).

## Yeniden yayınlama (`02` §5.2, 2026-12-25)
- **Kim/ne zaman:** ilan sahibi, `active` olup süresi dolmuş ilanında "Yeniden yayınla" (onay penceresi).
- **Etki:** ilan `pending` olur, moderatör onayından sonra yeni geçerlilik süresiyle yayına döner. Doğrudan yayına dönmez: yayına alma yetkisi yalnız moderatördedir; sahibi bu arada içeriği ve fotoğrafı güncelleyebilir.
- **Sınır:** onay bekleyen ilan sınırı yenilemede de uygulanır (istemci). İlan beklerken ona ait bekleyen talepler onaylanamaz.
- **Kural:** `ownerRenewsItem` — yalnız sahibi, `expiresAt < request.time`, yalnız `status, updatedAt`.

## Sayfalama (`02` §6, 2026-12-25)
- İlanlar ve İlanlarım listeleri **20'şer** gösterilir; altta "Daha fazla göster". Sekme, arama, filtre veya sıralama değişince ilk sayfaya dönülür.
- **Yayındaki ilanlar veri tarafında sayfalanır** (Aşama 8): her tür için ayrı sorgu, `limit(20)`; "Daha fazla göster" sınırı 20 artırır (canlı akış korunur; `startAfterDocument` yerine).
- **Tümünün yüklendiği durumlar:** arama, filtre veya yakınlık sıralaması açıkken (Firestore metin araması yapamaz) sınır kaldırılır; kapanınca sayfalı sorguya dönülür. Eşleşme önerisi onay anında tüm yayınları bir kez okur. Eski 200 sınırı kalktı.
- **Sayımlar** (sekme ve ana sayfa) sunucuda `count()` ile yapılır; süresi dolanlar sayılmaz. Akış her değiştiğinde yenilenir; yüklü sayfanın dışındaki bir değişiklik sayıya bir sonraki yenilemede yansır.
- Sayfada olmayan bir ilana (bildirim, favori, talep bağlantısı) gidilince detay ilanı tek başına okur.
- **İndeks:** `items(status, type, createdAt↓)` ve `items(status, type, expiresAt↑)`; uygulamadan önce yayınlanmalıdır.
- İlanlarım (kullanıcının kendi ilanları) ekranda sayfalanır. Moderasyon, talepler, mesajlar, bildirimler, günlük (en yeni 200) ve kullanıcılar sayfalanmadı.

## Favoriler (US-16, Aşama 8)
- **Kim:** `user`, `moderator`, `admin` (misafir ve `viewer` yok). Yalnız kendi favorilerini okur, ekler, siler.
- **Ekleme:** ilan detayında kalp düğmesi; yalnız yayındaki ve kendisine ait olmayan ilan.
- **Liste:** ana sayfa "Favorilerim". Yayından kalkan ve artık okunamayan ilan "İlan artık görüntülenemiyor" satırı olarak kalır, oradan kaldırılır.
- **Veri:** `favorites/{userId}_{itemId}` (`04` §3.15). Bildirim veya sayaç yoktur.
- **Test:** FV-1 sağlayıcı ekle/çıkar · FV-2 detayda düğme görünürlüğü · FV-3 liste ve görüntülenemeyen ilan · FV-4 küçük ekran ×2 taşma yok · FV-5 kural testleri (`test_rules/`).

## Testler: yenileme ve sayfalama
YS-1 sağlayıcı yenileme koşulları · YS-2 detayda düğme görünürlüğü ve onay · YS-3 20'şer gösterim ve filtrede sıfırlama · YS-4 İlanlarım sayfalama · YS-5 kuralda yenileme geçişi · VS-1 sunucu sınırı ve "Daha fazla göster" · VS-2 aramada tümü, temizlenince sayfalı · VS-3 sunucu sayımı · VS-4 sayfada olmayan ilanın detayı.

**Çalıştırıldı (2026-12-25):** `test/renew_paging_test.dart` (YS-1…YS-5); tüm paket 645 test geçti, `flutter analyze` uyarısız. Kural `mobilders-app`'e yayınlandı (2026-12-25); emülatörde ve cihazda denenmedi.

## Bilinen sınırlar
- Kurallar ve dizinler yayınlandı; yayınlanmasaydı liste/ilan ekranları hata verirdi (`permission-denied` veya `failed-precondition`). Kurallar emülatörle **test edilmedi**; bu modülün kuralları en karmaşık olanlardır, Rules Playground ile elle denenmelidir (prompt §9 kontrol listesi).
- 5 bekleyen sınırı ve hassas veri denetimi **yalnız istemcide**; kural zorlayamaz.
- Moderatör **kendi** ilanını onaylayabilir (bilerek; tek hesapla deneme için). Sonraki sürümde karar.
- Onay/ret işlem günlüğüne yazılır (2026-12-25, `modules/admin.md` §7; kural yayınlandı).
- Fotoğraf, talep, şikayet ayrı modüllerdedir. Süresi geçen ilan yalnızca gizlenir.

## Test özeti
Model, anahtar kelime, hassas veri, doğrulayıcı, provider, ekran (liste, detay matrisi, form, ilanlarım, kuyruk, rozet) testleri; numaralar prompt §9'da.

## İlan paylaşma (US-17, 2026-12-31)
- Yayındaki ilanın detayında **Paylaş** düğmesi; misafir de kullanabilir. Sistemin paylaşım sayfası açılır.
- Metin: tür, başlık, ilçe, kategori, tarih ve "Bulan Var". **Açıklama, konum ve kişi bilgisi eklenmez.**
- Uygulamaya açan bağlantı (deep link) yoktur.
- Paket: `share_plus`. Test: PY-T1…T2.

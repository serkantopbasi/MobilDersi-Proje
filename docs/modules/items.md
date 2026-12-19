# Modül 04 – İlanlar (`items`)

> Durum: **Kodlandı, otomatik testler geçti (242/242). Kurallar ve dizinler 2026-12-19'da `mobilders-app`'e yayınlandı (emülatörle test edilmedi); cihazda denenmedi** (2026-12-17). Ayrıntılı prompt: [`docs/prompts/items.md`](../prompts/items.md).
> Kaynaklar: `02` §3 (US-10…15), §5.1–5.2 · `04` §3.7 · `05` S-06, S-07, S-10, S-11, S-21.

## Amaç ve kapsam
Kayıp ve bulunan eşya **ilanlarının** verilmesi, onaydan geçerek yayınlanması, aranması ve yönetilmesi. Onay/ret kuyruğu (S-21) bu modüldedir, çünkü onay olmadan hiçbir ilan yayına giremez.
Kapsam dışı: fotoğraf (`photoCount` hep 0), talep/eşleşme/teslim, şikayet, favori, `audit_logs`, sayfalama (ilk 200 yayın), push.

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

## Bilinen sınırlar
- Kurallar ve dizinler yayınlandı; yayınlanmasaydı liste/ilan ekranları hata verirdi (`permission-denied` veya `failed-precondition`). Kurallar emülatörle **test edilmedi**; bu modülün kuralları en karmaşık olanlardır, Rules Playground ile elle denenmelidir (prompt §9 kontrol listesi).
- 5 bekleyen sınırı ve hassas veri denetimi **yalnız istemcide**; kural zorlayamaz.
- Moderatör **kendi** ilanını onaylayabilir (bilerek; tek hesapla deneme için). Sonraki sürümde karar.
- Onay/ret **işlem günlüğüne yazılmıyor** (`audit_logs` henüz yok).
- Fotoğraf, talep, şikayet, favori yok. Süresi geçen ilan yalnızca gizlenir.
- İlk 200 yayın listelenir; sayfalama yok.

## Test özeti
Model, anahtar kelime, hassas veri, doğrulayıcı, provider, ekran (liste, detay matrisi, form, ilanlarım, kuyruk, rozet) testleri; numaralar prompt §9'da.

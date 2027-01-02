# PROMPT – Ortak mimari ve kodlama kuralları (her modül prompt'u buna uyar)

> **Sonradan derlendi (2027-01-02).** Çalışan projeye bakılarak yazıldı; geliştirme sırasında aynen bu metin verilmedi. O sırada verilen komutlar: [`00-prompt-history.md`](00-prompt-history.md).

## Mimari
- Katmanlar: `models` → `repositories` / `services` → `providers` → `screens` / `widgets`. Ortak yardımcılar `core/`.
- Ekran Firebase'e doğrudan erişmez; depo soyut arayüz + Firebase uygulaması olarak yazılır (testte sahtesi verilir).
- Durum yönetimi `provider` (`ChangeNotifier`).
- **Cloud Functions ve Storage yoktur**; fotoğraf ve ses Firestore'da base64 tutulur.

## Kodlama
- Arayüz yalnız Türkçe (`tr_TR`); renkler ve boşluklar tema sabitlerinden (`core/app_theme.dart`).
- Her liste ve veri ekranında yükleniyor, hata ve boş durumları.
- Küçük ekran ve büyük yazıda (×2) taşma olmaz; dokunma hedefi ≥ 48 dp.
- Hatalar `dataErrorMessage` ile Türkçeye çevrilir; ayrıntı sızdırılmaz.
- Kullanıcı yazmaları `whenOnline` içinde yapılır.
- `flutter analyze` sıfır uyarı.

## Güvenlik
- Yetki `firestore.rules`'ta zorunlu kılınır; arayüzde gizlemek yetki sayılmaz.
- Açık depo: anahtar ve yapılandırma dosyaları commit edilmez.
- Kural yayını ayrıca onay gerektirir.

## Süreç (PDD)
Sıra: `02` gereksinim → modül dokümanı → prompt → kurallar → depo → sağlayıcı → ekran → test → üst dokümanlar. Doğrulanmayan şey "denendi" ya da "yayında" diye yazılmaz.

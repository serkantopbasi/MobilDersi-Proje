# PROMPT 13 — İlanlar sayfası yeniden tasarımı (S-06) — v1

> Bağlı belgeler: [`visual-design.md`](visual-design.md) · [`home-redesign.md`](home-redesign.md) · [`items.md`](items.md) (davranış, veri, filtre kuralları değişmez) · [`../05-ui-ux-guidelines.md`](../05-ui-ux-guidelines.md)
> Kapsam: **yalnızca görünüm**. `ItemsProvider`, filtre/arama mantığı, rota ve erişim kuralları aynı kalır.

## 1. Amaç (kullanıcı isteği, 2026-12-20)
"İlan sayfasını ana sayfa kadar profesyonel, **canlı renklerle** güncelle." Sayfa düz bir liste gibi duruyordu: sönük sekmeler, sıradan arama alanı, aynı tonda kartlar.

## 2. Görsel dil
- **Tür renkleri (anlam taşır, tek başına bilgi değildir — metin/ikon da var):** Kayıp = canlı turuncu (`tertiary`), Bulunan = canlı teal (`primary`). Sayfa boyunca aynı eşleme.
- Beyaz zemin + sol üst yumuşak teal çeyrek daire (BrandBackground) aynen kalır. Yalnızca açık tema.
- Köşe yarıçapları `AppSpacing`; dolu rozet metinleri ≥ 12 sp, kontrast ≥ 4,5:1 (rozet zemini rengi %22 koyulaştırılır).

## 3. Bölümler (yukarıdan aşağıya)
1. **AppBar:** başlık "İlanlar" (w800). Altında **hap sekme çubuğu**: açık gri kapsül içinde iki sekme, seçili sekmeyi gösteren **dolu hap gösterge** (Kayıp: turuncu, Bulunan: teal); sekmeler arası kaydırırken gösterge rengi **akıcı geçer**. Sekme metinleri değişmez: `Kayıp (n)` / `Bulunan (n)`; yanlarında ikon.
2. **Arama + filtre:** dolgulu (beyaz) hap arama alanı, hafif gölge, `labelText: 'Ara'`; sağında `Filtre` düğmesi (etkin filtre sayısı rozetli, etkinse dolu ana renk).
3. **Etkin filtre çipleri:** filtre varsa arama satırının altında silinebilir çipler (`Kategori: …`, `İlçe: …`) ve "Temizle"; çipin ✕'i yalnız o filtreyi kaldırır. Filtre yoksa bölüm yoktur.
4. **Liste:** kartlar arası ritim aynı; kartlar sırayla yukarıdan aşağıya girer (`FadeSlideIn`).

## 4. `ItemCard` (tüm listelerde ortak: İlanlar, İlanlarım, Moderasyon, ana sayfa)
- **Sol vurgu şeridi** (5 px, tür renginde) — kartı bir bakışta ayırt ettirir.
- Tür etiketi artık **dolu** (koyulaştırılmış tür rengi + beyaz metin + ikon).
- **"Yeni" rozeti:** `createdAt` son 48 saatteyse etiketin yanında küçük "Yeni" (`now` parametresiyle test edilir).
- Kategori ikon kutusu, başlık, `İlçe · tarih`, açıklama ve (İlanlarım'da) durum rozeti **aynı kalır**; metinler ve semantik değişmez.

## 5. Durumlar
Yükleniyor: ortalanmış `CircularProgressIndicator` (değişmez). Boş / filtreli boş / hata: mevcut `EmptyState` ve `ErrorBanner` ("Yeniden dene", "Filtreleri temizle" metinleri aynen).

## 6. Erişilebilirlik ve hareket
Sekme/arama/filtre ≥ 48 dp; yazı ölçeği 2.0 ve 320×568'de taşma yok; hareket azaltmada geçişler anlıktır; renk tek başına anlam taşımaz (etiket + ikon).

## 7. Test planı (`test/items_redesign_test.dart`)
| Kod | Doğrulama |
|---|---|
| R-1 | Sekme çubuğunda `Kayıp (n)` / `Bulunan (n)` metinleri ve ikonlar var; sekme değişince liste değişir |
| R-2 | Seçili sekme göstergesi rengi Kayıp'ta turuncu (`tertiary` ailesi), Bulunan'da teal; geçiş sırasında ara renk |
| R-3 | Filtre uygulanınca çip görünür, ✕ yalnız o filtreyi kaldırır, "Temizle" hepsini |
| R-4 | Filtre yokken çip bölümü yok |
| R-5 | `ItemCard`: kayıp/bulunan vurgu şeridi rengi; etiket dolu; "Yeni" yalnız ≤ 48 saatte |
| R-6 | Taşma yok: 320×568 ve ×2.0 yazı, dolu/boş/filtreli |
| R-7 | Mevcut `items_screens_test` ve `visual_widgets_test` davranışları bozulmadı |

## 8. Süreç kaydı
| Tarih | Olay |
|---|---|
| 2026-12-20 | Prompt v1 yazıldı (kullanıcı: "ilan sayfasını canlı renklerle çok profesyonel yap"). Kod bu şartnameden sonra yazılacak. |
| 2026-12-20 | Kod: `ItemCard` (5 px tür renkli sol şerit, dolu koyulaştırılmış etiket, 48 saat "Yeni" rozeti); `ItemsScreen` (hap sekme çubuğu `_PillTabs` — renk akıcı geçişli gösterge, dolgulu arama, etkinse dolu filtre düğmesi, silinebilir `_FilterChips`). Sekme metinleri/davranış aynı. |
| 2026-12-20 | Test: `test/items_redesign_test.dart` (R-1…R-6, 8 test). Bulgular: `Tab(icon+child)` dikey `Column` kurar ve 2× yazıda taşar → `Tab(child: Row)` + `FittedBox` kullanıldı (mevcut L-9 yakaladı). Tüm testler geçti (**439**), analiz yeni sorun üretmedi. **Cihazda gözle denenmedi** (renk canlılığı ve gösterge geçişi yalnız gerçek ekranda değerlendirilir). |

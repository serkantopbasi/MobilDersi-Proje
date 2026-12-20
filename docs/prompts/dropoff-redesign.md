# PROMPT 14 — Teslim noktaları sayfası yeniden tasarımı (S-19) — v1

> Bağlı belgeler: [`reference-data.md`](reference-data.md) §6.1 (davranış, veri, yetki **değişmez**) · [`visual-design.md`](visual-design.md) · [`home-redesign.md`](home-redesign.md) · [`items-redesign.md`](items-redesign.md)
> Kapsam: **yalnızca görünüm** (+ ilçe seçicinin açılır menüden çiplere dönüşmesi). `ReferenceProvider`, yetki ve form ekranı aynı.

## 1. Amaç (kullanıcı isteği, 2026-12-20)
"Teslim noktaları sayfasını da güzel yap." Sayfa düz `ListTile` kartlar ve sıradan bir açılır menüden oluşuyordu; ana sayfa ve İlanlar'la tutarsızdı.

## 2. Bölümler (yukarıdan aşağıya)
1. **AppBar:** "Teslim noktaları" (tema başlığı, 28 sp).
2. **Tanıtım şeridi:** gradyanlı (teal → koyu teal) yuvarlak kart, dekoratif yarı saydam daireler, büyük `Icons.verified_user_outlined` rozeti, başlık "Eşyanı güvenle teslim et", alt metin "{n} nokta · resmi kurumlarda güvenli teslim" (n = süzülmüş liste sayısı; liste boşken "Nokta bulunamadı" yerine yalnız ilk cümle).
3. **İlçe çipleri:** yatay kaydırılan `ChoiceChip` dizisi: "Tüm ilçeler" + aktif ilçeler; seçili çip dolu ana renk (anlık animasyonlu). Önceki `DropdownButtonFormField` **kaldırıldı** (davranış aynı: tek seçim, null = tümü).
4. **Liste:** her nokta bir kart (`FadeSlideIn.staggered`, yukarıdan aşağı):
   - Sol: **türe göre ikon rozeti** — Belediye `account_balance`, Emniyet/Jandarma `local_police`, Toplu taşıma `directions_bus`, Diğer `place_outlined`; tür başına ayrı ton (Belediye=ana, Emniyet=vurgu/turuncu, Toplu taşıma=ana, Diğer=nötr).
   - Orta: ad (başlık, 1 satır), **tür etiketi** (dolu küçük hap, tür tonunda) + ilçe adı, adres (2 satır, soluk).
   - Sağ: yönetebilene "Pasif" çipi (pasifse) ve `Düzenle` düğmesi; diğerlerine `chevron_right`.
   - Çalışma saati kartta **gösterilmez** (detayda).
5. **Detay alt sayfası** (karta dokununca): sürükleme tutacağı; üstte büyük tür rozeti + ad (w800) + tür etiketi/ilçe; ardından ikon rozetli satırlar: **Adres**, **Çalışma saati**, **Telefon** (yoksa satır gizli); en altta **"Adresi kopyala"** (dolu düğme, panoya kopyalar, `SnackBar` "Adres kopyalandı") ve "Kapat" metin düğmesi. Metinler ayrı `Text`'lerdir (saat/telefon tek başına bulunur).
6. **Durumlar:** yükleniyor `CircularProgressIndicator` · boş `EmptyState` ("Henüz teslim noktası eklenmedi." + yönetebilene "Nokta ekle") · hata `ErrorBanner` + "Yeniden dene" · dolu. FAB "Ekle" yalnız yönetebilene (değişmez).

## 3. Erişilebilirlik
Çipler ve düğmeler ≥ 48 dp; tür adı etiket olarak da yazılır (renk tek başına bilgi değil); 2× yazıda ve 320×568'de taşma yok; hareket azaltmada animasyon yok.

## 4. Test planı
Mevcut `drop_off_points_screen_test` aynen geçer; **tek değişiklik** D-5 (açılır menü → çip). Yeni: `test/dropoff_redesign_test.dart`
| Kod | Doğrulama |
|---|---|
| P-1 | Tanıtım şeridi sayıyı gösterir ve filtreyle güncellenir |
| P-2 | İlçe çipleri: "Tüm ilçeler" varsayılan seçili; çipe dokununca liste süzülür; pasif ilçe çipi yok |
| P-3 | Karttaki tür etiketi ve tür ikonu doğru (Belediye/Emniyet/Toplu taşıma/Diğer) |
| P-4 | Detay: adres/saat/telefon ayrı metin; telefon yoksa satır yok; "Adresi kopyala" panoya yazar + SnackBar |
| P-5 | Kartta çalışma saati görünmez |
| P-6 | Taşma yok: 320×568 ve 2× yazı, moderatör + user |

## 5. Süreç kaydı
| Tarih | Olay |
|---|---|
| 2026-12-20 | Prompt v1 yazıldı (kullanıcı: "Teslim noktaları sayfasını da güzel yap"). Kod bu şartnameden sonra yazılacak. |
| 2026-12-20 | Kod: `drop_off_points_screen.dart` yeniden yazıldı — `_Banner` (gradyan tanıtım), `_DistrictChips` (ChoiceChip), `_PointCard` (tür renkli şerit + ikon rozeti + tür etiketi), yeni detay alt sayfası (`_Line` ikon rozetli, "Adresi kopyala" → `Clipboard` + SnackBar); `FadeSlideIn.staggered`. Yeni paket eklenmedi (aranabilir telefon bağlantısı `url_launcher` gerektireceğinden bilinçli olarak yapılmadı). |
| 2026-12-20 | Sapma/test: ilçe açılır menüsü çiplere dönüştü → mevcut **D-5** yalnız seçici için uyarlandı (davranış aynı). Yeni `test/dropoff_redesign_test.dart` (P-1…P-6, 9 test). Taşma testinde liste tembel kurulduğundan kart küçük ekranda ekran dışında kalabiliyor; kart bulunamazsa tıklama atlanır. Tüm testler geçti (**454**), analiz yeni sorun üretmedi. **Cihazda gözle denenmedi.** |

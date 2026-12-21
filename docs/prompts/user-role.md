# PROMPT 15 — Normal kullanıcı (`user`) yolculuğu: inceleme ve adım adım iyileştirme — v1

> Bağlı belgeler: [`navigation-dashboard.md`](navigation-dashboard.md) · [`items.md`](items.md) · [`claims-handover.md`](claims-handover.md) · [`home-redesign.md`](home-redesign.md) · [`items-redesign.md`](items-redesign.md) · [`visual-design.md`](visual-design.md)
> Karar (kullanıcı, 2026-12-21): misafirden sonra **`user`** rolüyle gidilir; "adım adım, sorunsuz". Her adım: şartname → kod → test → süreç kaydı; bir adım bitmeden diğerine geçilmez.

## 1. Rol özeti
`user`: giriş yapmış, ilan verebilen, talep açabilen standart kullanıcı. Alt çubuk (5): **Ana Sayfa · İlanlar · İlan Ver · Bildirimler · Profil** (`RoleAccess`). Ana sayfa kartları: Kayıp ilanı ver · Bulunan eşya ilanı ver · İlanlarım · Taleplerim · Eşleşme önerilerim · Teslim noktaları.

## 2. Ekran envanteri ve görsel durum
| Ekran | Dosya | Yeni görsel dil | Not |
|---|---|---|---|
| Ana Sayfa | `home/dashboard_screen.dart` | ✔ (home-redesign) | **Bulgu B-1** (aşağıda) |
| İlanlar | `items/items_screen.dart` | ✔ (items-redesign) | — |
| İlan detayı | `items/item_detail_screen.dart` | ✘ | eski kart/başlık düzeni |
| İlan Ver / düzenle | `items/item_form_screen.dart` | ✘ | düz form; tür seçimi, bilgi bandı sıradan |
| İlanlarım | `items/my_items_screen.dart` | kısmen (ItemCard) | düz liste, üstte tek satır sayaç |
| Taleplerim / Talep formu | `claims/claims_screen.dart`, `claim_form_screen.dart` | ✘ | |
| Eşleşme önerilerim | `claims/match_suggestions_screen.dart` | ✘ | |
| Teslim (handover) | `claims/handover_screen.dart` | ✘ | 369 satır, karmaşık |
| Bildirimler | `ComingSoonScreen` | ✘ | **yer tutucu**; gerçek modül yok (kapsam kararı gerekir) |
| Profil | `profile/profile_stub_screen.dart` | ✘ | "Geçici" yer tutucu; yalnız ad/e-posta/çıkış |
| Teslim noktaları | `reference/drop_off_points_screen.dart` | ✔ (dropoff-redesign) | — |

## 3. Bulgular
| # | Bulgu | Karar |
|---|---|---|
| B-1 | Ana sayfadaki **"Kayıp ilanı ver"** ve **"Bulunan eşya ilanı ver"** kartlarının ikisi de aynı İlan Ver sekmesini açıyor; form her zaman "Kaybettim" ile başlıyor → "Bulunan" kartı **yanlış türle** açılır | **Adım 1** ile düzelt |
| B-2 | İlan detayı, formu, İlanlarım, talep ekranları eski görsel dilde (ana sayfa/İlanlar ile tutarsız) | Adımlarda yenilenecek |
| B-3 | Profil ve Bildirimler yer tutucu | Profil: sade ama gerçek (adım 6). Bildirimler: ayrı modül, **kapsam dışı bırakılıp açıkça "yakında" kalır** (adım 7'de kullanıcıyla netleşir) |
| B-4 | `ComingSoonScreen` "Bu bölüm bir sonraki sürümde eklenecek." → dürüst ama sönük | Adım 7 |

## 4. Adım planı
| Adım | İçerik | Durum |
|---|---|---|
| 1 | Ana sayfa kartları: kayıp/bulunan kartı doğru türle formu açsın (B-1) | **✔ tamamlandı (2026-12-21)** |
| 2 | İlan Ver formu görseli (tür seçimi, bilgi bandı, alanlar, gönder) — §5b | **✔ tamamlandı (2026-12-21)** |
| 3 | İlanlarım (durum özeti, kota, ret nedeni, boş durum) — §5c | **✔ tamamlandı (2026-12-21)** |
| 4 | İlan detayı — §5d | **✔ tamamlandı (2026-12-21)** |
| 5 | Talepler, talep formu, eşleşme önerileri — §5e (teslim planı konum işiyle ayrı) | **✔ tamamlandı (2026-12-21)** |
| 6 | Profil — §5f | **✔ tamamlandı (2026-12-21)** |
| 7 | Bildirimler (yer tutucu kararı) — §5g | **✔ tamamlandı (2026-12-21)** |

## 5. Adım 1 şartnamesi — doğru türle form
- "Kayıp ilanı ver" ve "Bulunan eşya ilanı ver" kartları artık **sekme değiştirmez**; `ItemFormScreen(initialType: …)` sayfasını `Navigator.push` ile açar (geri oku ile ana sayfaya dönülür). Tür seçimi (`Kaybettim/Buldum`) o türle **önceden seçili** gelir, kullanıcı yine değiştirebilir.
- Sayfa modunda başarılı gönderimde: "İlanınız onaya gönderildi." SnackBar'ı gösterilir ve sayfa **kapanır** (form temizlenip açık kalmaz). İlan Ver **sekmesi** (parametresiz) davranışı aynı kalır (başarıda form temizlenir).
- Sayfa modunda kirli formla geri → mevcut "Değişiklikler silinecek" onay penceresi (düzenleme modundaki gibi).
- Alt çubuk **İlan Ver** sekmesi, hâlâ varsayılan "Kaybettim" ile açılır.
- Test (`test/user_role_test.dart`): U-1 "Kayıp" kartı → form "Kaybettim" seçili; U-2 "Bulunan" kartı → "Buldum" seçili; U-3 sayfa modunda başarı → sayfa kapanır + SnackBar; U-4 sekme modu başarıda form açık kalır ve temizlenir; U-5 kirli formla geri onay sorar; U-6 mevcut D-1…D-9, N- testleri geçer.

## 5b. Adım 2 şartnamesi — İlan Ver / düzenle formu görseli (S-10)
Yalnız görünüm; alanlar, etiketler, doğrulama, hata metinleri, gönderim ve sekme/sayfa modu **aynı** (mevcut `item_form_test` aynen geçmeli).
1. **Tür başlığı (banner):** formun en üstünde türe göre renkli yumuşak kart (tür geçişinde animasyonlu renk): Kaybettim → turuncu ton, ikon `search_off`, "Kaybettiğin eşyayı duyur" / "Bilgileri gir; moderatör onayından sonra yayınlanır."; Buldum → teal ton, ikon `inventory_2_outlined`, "Bulduğun eşyayı sahibine ulaştır" / "Eşyanın nerede olduğunu yaz; sahibi seninle eşleşsin."; düzenleme modunda "İlanını güncelle" / "Düzenleyip yeniden onaya gönder."
2. **Tür seçici:** `SegmentedButton` kalır (`Kaybettim`/`Buldum`), segmentlere ikon eklenir, seçili segment tür renginde dolu (koyulaştırılmış turuncu / teal, beyaz metin), yükseklik ≥ 48, seçili onay işareti gösterilmez. Düzenlemede ve meşgulken devre dışı (değişmez).
3. **Gizlilik uyarısı:** aynı metin, `shield_outlined` ikonlu, `tertiaryContainer` kartta (metin birebir korunur; testte tek bulunur).
4. **Bölümler (kart):** "Eşya bilgileri" (Başlık · Kategori · Açıklama) ve "Nerede ve ne zaman" (İlçe · Mahalle · Tarih · Konum notu); her bölüm ikonlu başlıklı bir `Card`. Alan sırası ve etiketleri değişmez (Mahalle yalnız mahallesi olan ilçede, Konum notu yalnız Buldum'da).
5. **Gönder:** `FilledButton.icon` (`send_outlined`; meşgulken ikon yerine yükleniyor), etiket "Onaya gönder"/"Yeniden gönder" aynı; altında küçük açıklama "İlanın moderatör onayından sonra yayınlanır." (yalnız yeni ilanda).
6. **Hareket:** banner, bölümler ve gönder satırı `FadeSlideIn.staggered` (yukarıdan aşağı); hareket azaltmada animasyonsuz.
7. **Erişilebilirlik:** banner anlamsal başlık; renk tek başına bilgi taşımaz (metin + ikon); 320×568 ve 2× yazıda taşma yok.
8. **Test (`test/user_role_test.dart`):** U-6 banner türe göre metin/ikon değiştirir; U-7 tür seçici seçili segment tür renginde; U-8 iki bölüm başlığı ve alan etiketleri yerinde; U-9 gönder açıklaması yeni ilanda var, düzenlemede yok; U-10 taşma yok (320×568, ×2.0, Buldum + mahalleli ilçe).

## 5c. Adım 3 şartnamesi — İlanlarım (S-11)
Yalnız görünüm + küçük bilgi eklemeleri; veri, sıralama, durum rozeti metinleri, "Yeniden dene" ve `Onay bekleyen: n/5` metni **aynı** (M-1…M-4 aynen geçmeli).
1. **Özet şeridi** (liste doluyken, en üstte): 3 mini kart — **Yayındaki** (durumu `active` ve süresi dolmamış), **Onayda** (`pending`), **Diğer** (kalan her durum: reddedilen, eşleşen, teslim edilen, kapanan, süresi dolan…). Sayılar `ItemsProvider.myItems`ten türetilir; sayaç animasyonlu (ana sayfadaki bileşenle **ortak**: `StatCard`/`StatsRow` `lib/widgets/stat_tiles.dart`; `HomeStats` da bunu kullanır — kopya kod yok). Etiketler rozet metinlerinden **farklıdır** ("Yayında/Onay bekliyor" rozetleriyle çakışmaz).
2. **Onay kotası kartı:** "Onay bekleyen: n/5" (metin birebir) + ince ilerleme çubuğu (n/5); dolunca çubuk hata renginde ve yanında "Sınıra ulaştın" (yeni ilan verilemez kuralıyla uyumlu bilgi).
3. **Kartlar:** mevcut `ItemCard(showStatus: true)`; **reddedilmiş** ilanda durum rozetinin altında "Ret nedeni: …" satırı (`rejectionReason` doluysa; en çok 2 satır). Kartlar `FadeSlideIn.staggered` (yukarıdan aşağı).
4. **Boş durum:** aynı başlık/metin ("Henüz ilan vermediniz." / "İlan Ver sekmesinden…") + **"İlan ver"** eylemi → `ItemFormScreen(initialType: lost)` sayfası (Adım 1'in sayfa modu). Özet şeridi ve kota boşken gösterilmez.
5. **Erişilebilirlik:** 320×568 ve 2× yazıda taşma yok; sayaçta hareket azaltma etkinse anlık değer.
6. **Test (`user_role_test.dart`):** U-11 özet sayıları (yayındaki/onayda/diğer; süresi dolan "Diğer"e sayılır); U-12 kota çubuğu değeri ve dolu durumda "Sınıra ulaştın"; U-13 ret nedeni yalnız reddedilen ve nedeni olan kartta; U-14 boş durumda "İlan ver" formu `lost` ile açar, özet/kota yok; U-15 taşma yok (320×568, ×2.0); U-16 ana sayfa istatistikleri ortak bileşenle hâlâ doğru (home testleri aynen geçer).

## 5d. Adım 4 şartnamesi — İlan detayı (S-07)
Yalnız görünüm; eylemler, rol/durum koşulları, onay diyalogları ve `_Row` metinleri ("Kategori: …") **aynı** (mevcut detay/talep testleri aynen geçmeli).
1. **Başlık kartı:** türe göre gradyan (Kayıp turuncu, Bulunan teal, `_typeColor` mantığı), solda kategori ikonu (`categoryIcon(ref.categoryIconKey)`), başlık beyaz `headlineSmall` (anlamsal başlık, en çok 3 satır).
2. **Rozetler:** tür `Chip` + `StatusChip` başlık kartının hemen altında (aynen).
3. **Bilgi kartı:** satırlar (kategori, konum, konum bloğu, tarih…) tek `Card` içinde; **Açıklama** ayrı `Card`, ikonlu "Açıklama" başlığı + metin. `Divider` kalkar.
4. **Eylemler:** aynı düğmeler, tam genişlik; alt bölümde "İşlemler" ayrımı gerekmez.
5. **Hareket:** kartlar `FadeSlideIn.staggered`. 320×568 ve 2× yazıda taşma yok.
6. **Test (`user_role_test.dart`):** U-17 başlık kartı başlığı ve türe göre renk; U-18 açıklama ayrı kartta ("Açıklama" başlığı), bilgi satırları yerinde; U-19 taşma yok (320×568, ×2.0, uzun başlık); mevcut detay testleri değişmeden geçer.

## 5e. Adım 5 şartnamesi — Talepler, talep formu, eşleşme önerileri (S-13/14/15)
Yalnız görünüm; metinler, eylemler, doğrulama, sağlayıcı çağrıları **aynı** (mevcut claims testleri aynen geçmeli). **Teslim planı ekranı (`handover_screen.dart`) bu adımda değişmez**: konum paylaşımı (location) çalışmasıyla birlikte ayrı adımda ele alınır.
1. **Talep kartı:** solda duruma göre `IconBadge` (bekliyor/onaylandı/reddedildi/geri çekildi), başlık, durum rozeti ve tarih aynı; gelen taleplerde "Kanıt: …" `surfaceContainerHighest` zeminli kutuda. Kartlar `FadeSlideIn.staggered`.
2. **Talep formu:** eşya kartı türe göre (Bulunan→teal) ikonlu rozetli; uyarı kutusuna `shield_outlined`; gönder `FilledButton.icon` (`send_outlined`) + altında "Talebin moderatör kararına sunulur." notu; bölümler `FadeSlideIn.staggered`.
3. **Eşleşme önerisi kartı:** solda `link` rozeti, kartlar `FadeSlideIn.staggered`; puan çubuğu/nedenler aynı.
4. **Taşma:** 320×568 ve 2× yazıda yok.
5. **Test (`user_role_test.dart`):** U-20 talep kartı durum ikonları ve gelen kartta kanıt kutusu; U-21 talep formu not + ikonlu gönder, mevcut metinler yerinde; U-22 öneri kartı rozeti; U-23 taşma yok (üç ekran, 320×568 ve ×2.0).

## 5f. Adım 6 şartnamesi — Profil
Yalnız görünüm + hızlı erişim; ad/e-posta/rol metinleri ("Rol: …"), "Çıkış yap" davranışı (`signOut` doğrudan) **aynı** (V-7 aynen geçmeli). Ayarlar/ad değiştirme bu adımın dışında (profile-settings modülü).
1. **Başlık kartı:** teal gradyan; beyaz halkalı avatar (baş harf), ad (beyaz), e-posta (beyazımsı), rol çipi `Rol: …` (yarı saydam beyaz zemin, beyaz yazı).
2. **Hızlı erişim:** "İlanlarım" ve "Talepler" satırları (ikonlu `ListTile` kartı, ok işareti) → `MyItemsScreen` / `ClaimsScreen` sayfaları. Yalnız yetkili rollerde (`user`, `moderator`, `admin`; `viewer` hariç — viewer ilan/talep açamaz).
3. **Hesap kartı:** aynı satırlar; "Çıkış yap" aynı düğme (`OutlinedButton.icon`, hata renginde ikon/yazı).
4. **Hareket:** bölümler `FadeSlideIn.staggered`; 320×568 ve 2× yazıda taşma yok.
5. **Test (`user_role_test.dart`):** U-24 başlık kartında ad/e-posta/rol; U-25 hızlı erişim user'da var, viewer'da yok, dokununca ilgili sayfa açılır; U-26 çıkış `signOut` çağırır (V-7 ile birlikte); U-27 taşma yok.

## 5g. Adım 7 şartnamesi — Bildirimler (yer tutucu kararı)
**Karar (B-3):** gerçek bildirim modülü (push/uygulama içi akış) bu kapsamda **yok**; yer tutucu **dürüst kalır** ("Bildirimler yakında" + "Bu bölüm bir sonraki sürümde eklenecek." metinleri aynen), ama boş değil: ne geleceğini söyler ve bugün aynı bilgiye giden kısayolları verir. Kullanıcı farklı isterse ayrı modül olarak planlanır.
1. `ComingSoonScreen`: `icon`, `hint`, `shortcuts` parametreleri (varsayılanlar eskiyle uyumlu); büyük ikon halesi, başlık (anlamsal), aynı sabit metin, ipucu.
2. Bildirimler: ikon `notifications_none_outlined`; ipucu "Talep kararları ve eşleşme önerileri burada anında görünecek."; kısayollar "Talepler" → `ClaimsScreen`, "Eşleşme önerileri" → `MatchSuggestionsScreen` ("Şimdilik buradan takip edebilirsin").
3. Hareket: `FadeSlideIn.staggered`; 320×568 ve 2× yazıda taşma yok.
4. Test (`user_role_test.dart`): U-28 metinler + ikon + ipucu; U-29 kısayollar ilgili sayfayı açar; U-30 kısayolsuz (varsayılan) kullanımda kısayol bölümü yok; U-31 taşma yok; mevcut `app_shell_test` aynen geçer.

## 6. Süreç kaydı
| Tarih | Olay |
|---|---|
| 2026-12-21 | Prompt v1: `user` envanteri, bulgular, adım planı ve Adım 1 şartnamesi yazıldı. Kod bu şartnameden sonra. |
| 2026-12-21 | **Adım 1 kodu:** `ItemFormScreen({initialType})` (sayfa modu: tür önceden seçili, başarıda sayfa kapanır, kirli geri onayı), `DashboardScreen` iki ilan-ver kartı artık sekme değil form sayfası açar (`_lostForm/_foundForm`). Sekme modu aynen korundu. |
| 2026-12-21 | **Adım 1 test:** `test/user_role_test.dart` U-1…U-5; mevcut `item_form_test`, `dashboard`, `items_screens` testleri değişmeden geçti. Tüm testler geçti (**459**), analiz yeni sorun üretmedi. Test notu: bulunan ilanda konum notu isteğe bağlıdır (boş bırakılabilir). **Cihazda gözle denenmedi.** |
| 2026-12-21 | **Adım 2** şartnamesi (§5b) yazıldı. Kod bu şartnameden sonra. |
| 2026-12-21 | **Adım 2 kodu:** `item_form_screen.dart` — `_TypeBanner` (türe göre animasyonlu gradyan başlık), `SegmentedButton` ikonlu ve tür renginde dolu, gizlilik uyarısı `shield` ikonlu, alanlar `_FormSection` kartlarına ("Eşya bilgileri", "Nerede ve ne zaman") gruplandı, gönder `FilledButton.icon` + "İlanın moderatör onayından sonra yayınlanır." (yalnız yeni ilan), `FadeSlideIn.staggered`. Alan etiketleri, doğrulama, gönderim ve sekme/sayfa modu aynı. |
| 2026-12-21 | **Adım 2 test:** `user_role_test.dart` U-6…U-10 (+ U-10 iki boyut); mevcut `item_form_test` (IF-1…) **değişmeden** geçti. Test bulgusu: küçük ekranda form listesi tembel kurulur, alanları bulmak için `scrollUntilVisible` + `ensureVisible` gerekir (kod hatası değil). Tüm testler geçti (**465**), analiz yeni sorun üretmedi. **Cihazda gözle denenmedi.** |
| 2026-12-21 | **Adım 3** şartnamesi (§5c) yazıldı. Kod bu şartnameden sonra. |
| 2026-12-21 | **Adım 3 kodu:** `lib/widgets/stat_tiles.dart` (`StatsRow`/`StatCard`/`CountUp`; ana sayfadaki özel `_StatCard`/`_CountUp` buraya taşındı, `HomeStats` bunu kullanır — kopya yok); `my_items_screen.dart` özet şeridi (Yayındaki/Onayda/Diğer), kota kartı (`Wrap` + ilerleme çubuğu, dolunca "Sınıra ulaştın"), boş durumda "İlan ver" eylemi; `ItemCard` reddedilmiş ilanda "Ret nedeni: …"; `StatusChip` metni `Flexible` + ellipsis. |
| 2026-12-21 | **Adım 3 test:** `user_role_test.dart` U-11…U-15 (+ iki boyut). Bulgu: büyük yazıda `StatusChip` ("Onay bekliyor") ve kota satırı taşıyordu → chip esnek yapıldı, kota satırı `Wrap` oldu (test ortamı Ahem yazı tipiyle harfleri geniş çizdiği için taşma erken görünür; gerçek cihazda 2× yazıda da oluşabilecek bir durumdu). Mevcut M-1…M-4 aynen geçti. Tüm testler geçti (**471**), analiz yeni sorun üretmedi. **Cihazda gözle denenmedi.** |
| 2026-12-21 | **Adım 4 kodu:** `item_detail_screen.dart` — `_HeaderCard` (türe göre gradyan, kategori ikonu, başlık), rozetler altında, bilgi satırları tek `Card`, "Açıklama" ayrı `Card` (Divider kalktı), `FadeSlideIn.staggered`. Eylemler/koşullar/diyaloglar değişmedi. |
| 2026-12-21 | **Adım 4 test:** `user_role_test.dart` U-17…U-19 (+ iki boyut). `guest_access_test` G-7 yalnız pencere yüksekliği arttırıldı (detay uzadığı için davet kartı tembel listede ekran dışında kalıyordu; davranış aynı). Tüm testler geçti (**512**; konum çalışmasının yeni testleri dahil). **Cihazda gözle denenmedi.** |
| 2026-12-21 | **Adım 5 kodu:** `claims_screen.dart` (durum `IconBadge`, gelen kartta kanıt kutusu, stagger), `claim_form_screen.dart` (eşya rozeti, `shield` uyarısı, ikonlu gönder + "Talebin moderatör kararına sunulur."), `match_suggestions_screen.dart` (`link` rozeti, stagger). Metinler/eylemler/doğrulama aynı. `handover_screen.dart` bilerek değişmedi (konum işiyle birlikte ayrı adım). |
| 2026-12-21 | **Adım 5 test:** `user_role_test.dart` U-20…U-23; mevcut talep testleri değişmeden geçti. Tüm testler geçti. Not: `dart format lib/widgets` komutu ilgisiz 3 dosyada (`brand_scaffold`, `floating_nav_bar`, `guest_prompt`) yalnız biçim farkı üretti — davranış değişmedi. **Cihazda gözle denenmedi.** |
| 2026-12-21 | **Adım 6 kodu:** `profile_stub_screen.dart` — teal gradyan başlık kartı (halkalı avatar, ad, e-posta, rol çipi), yalnız `viewer` dışı rollerde "İlanlarım"/"Talepler" hızlı erişim kartı, Hesap kartı, hata renkli "Çıkış yap"; `FadeSlideIn.staggered`. |
| 2026-12-21 | **Adım 6 test:** `user_role_test.dart` U-24…U-27 (+U-25b). `visual_widgets_test` V-7 yalnız pencere yüksekliği arttırıldı (sayfa uzadı; "Çıkış yap" kaydırılan listede aşağıda kalıyordu, davranış aynı). Tüm testler geçti (**545**). Not: tek `testWidgets` içinde ikinci `pumpWidget` önceki itilen rotayı korur — ayrı teste bölündü. **Cihazda gözle denenmedi.** |
| 2026-12-21 | **Adım 7 kodu:** `coming_soon_screen.dart` (ikon halesi, ipucu, "Şimdilik buradan takip edebilirsin" kısayolları; eski sabit metinler aynı), `app_shell.dart` Bildirimler sekmesi kısayollarla ("Talepler", "Eşleşme önerileri"). Gerçek bildirim modülü yok; yer tutucu açıkça "yakında" der (B-3 kararı). |
| 2026-12-21 | **Adım 7 test:** `user_role_test.dart` U-28…U-31; `app_shell_test` aynen geçti. Tüm testler geçti (**550**). **Cihazda gözle denenmedi.** `user` rolü yolculuğu (Adım 1–7) tamamlandı. |

# Modül: saved-search (kayıtlı arama)

> Durum (2026-12-31): kod + test; kural yayınlandı; cihazda denenmedi. Gereksinim: `02` US-33.

- Profil → **Kayıtlı aramalar**. Tür (kayıp/bulunan), isteğe bağlı kategori ve ilçe. En çok **5**.
- Aramaya uyan, **başkasının** yayındaki ilanı, arama kaydedildikten sonra yayınlandıysa **uygulama içi bildirim** olur. Push yoktur.
- Veri: `saved_searches/{uid}` = `{entries: [...], updatedAt}`; yalnız sahibi okur/yazar. Hesap silinince silinir.
- **Sınır:** bildirim cihazda türetilir; yalnız yüklü (en yeni) ilanlara bakılır. Uygulama kapalıyken haber verilmez.
- Test: KA-T1…T4, kural testi.

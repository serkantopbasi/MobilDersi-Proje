# Komut (prompt) günlüğü

> Yapay zekâya (Claude Code) hangi aşamada hangi komutun verildiğinin kaydıdır. **2027-01-02 tarihinde** konuşma kayıtlarından otomatik çıkarıldı; komutlar yazıldığı gibidir, yazım hataları düzeltilmedi.
>
> - Uzun yapıştırmalar (hoca duyurusu, terminal çıktısı) köşeli parantezle özetlendi.
> - "Do step N, then stop: …" biçimindekiler uygulamadaki adım düğmesine basılınca gönderilen metindir. Bazı kısa onaylar da düğmeyle gönderilmiş olabilir.
> - Seçenekli sorulara verilen yanıtlar ve ekran görüntüleri bu listede yoktur.
> - Saatler UTC’dir. Birkaç konuşma aynı anda açık olduğu için aynı günün komutları farklı konulara ait olabilir.
> - Her modülün şartnamesi ve sonucu: `docs/modules/` ve `docs/prompts/<modül>.md`.


## 2026-12-05 — Proje kurulumu, hoca duyurusu, Firebase hazırlığı

O günün commit’leri: `c5edc91` İlk commit: Flutter mobil ders projesi

| # | Saat | Komut |
|---|---|---|
| 1 | 08:15 | Şimdik Masa üstündeki Mobil klasörüne eriş içindeki abone-cep projesini bul bunu MobilDersProjesi olarak ismini değiş ve bu klasöre geçelim |
| 2 | 08:17 | Şimdi githuba eriş MobilDersi-Proje reposuna bağlamasını yap |
| 3 | 08:18 | ilk önce güvenlik için .env dosyasını gitogoreye göm repo public olduğu için sıkıntı yaşamayalım |
| 4 | 08:19 | Evet, commit atıp main'e gönder |
| 5 | 08:19 | pubspec.yaml'daki paket adını da güncelle |
| 6 | 08:26 | Şimdi sana hocanın projeden ne beklediyse onu yazıcam senden tmm mı kurulumları tamamlayalım ardından ne projesi yapacağımıza karar veririz [hocanın proje duyurusu yapıştırıldı] |
| 7 | 08:30 | protları .md doyalarına yazacağımız klasörü oluşturdun mu ana dizinde |
| 8 | 08:31 | Bak bu pdd çok önemli promtlarımız çok düzgün olmalı kesinlikle bunu. farkında ol tmm mı |
| 9 | 08:33 | Şimdi firebase bağlatısını yapıcam paket adı ne |
| 10 | 08:34 | burdayım |
| 11 | 08:37 | Şimdi sana bir şey sorucam projenin google-services.json dosyasını indirecem pc bu adda başka dosyalar var onları kaldır ama kaldırdığında projelerimize zarar vermez değil mi bunları ilgili proje klasörüne kopyalamıştık |
| 12 | 08:40 | iOS bundle ID'yi de aynı yap |
| 13 | 08:41 | İos adınıda düzenle |
| 14 | 08:41 | şimdi burdayım ilgli dosyaları güncelle bağlantı için |
| 15 | 08:43 | google-services.json'u gitignore'a ekle bu dosya önemli githuba gitmemeli |
| 16 | 08:45 | burdayım şuan |
| 17 | 08:46 | şimdi burdayım |
| 18 | 08:47 | senin benim firebaseme erişmin yok mu |
| 19 | 08:48 | Evet, Firestore'u oluştur sonra benim yapmam gerekenleride söyle devam edelim google ve şifre ile giriş ekletelim |
| 20 | 08:53 | Sadece şifre olsun mail olsun googleye gerek yok |
| 21 | 08:53 | Eklettim proje dosualarınıda ilgili proje dizinlerine eklettim |
| 22 | 08:55 | Hayır başlama |

## 2026-12-06 — Güvenlik kontrolü ve proje fikrinin seçimi

O günün commit’leri: `6a22529` Firebase kurulumu, paket adı ve PDD klasör yapısı

| # | Saat | Komut |
|---|---|---|
| 23 | 08:11 | Şimdi güvenlik açığı varmı ona göre ilk commitini at sonra başlarız |
| 24 | 10:11 | Proje fikri olarak kayıp eşya takip uygulaması yapsak nasıl olur acaba |
| 25 | 10:12 | Ben bir şehir içinde düşündüm bir eşyası kayıp olan kişi giriş yapsın birde eşyayı bulan kişi için giriş olsun nasıl |
| 26 | 10:13 | Ama hoca farklı girişler istiyor ya autozationda |
| 27 | 10:16 | Sen neyi öneriyorsun bak yanlış şeyi yapmayalım hocanın istekleri belli |
| 28 | 10:18 | Tmm şimdi xlsx dosyasını dolduralım sonra devam ederiz |

## 2026-12-09 — Kimlik doğrulama, logo

O günün commit’leri: `93e4a65` E-posta/şifre ile kimlik doğrulama, Firestore kuralları ve PDD dokümanları; `d48f78d` Uygulama logosu ve simgeleri (Android adaptif + iOS), giriş ekranında logo

| # | Saat | Komut |
|---|---|---|
| 29 | 16:37 | Şimdi başlayalım yavaştan kodlamaya başla ufaktan |
| 30 | 16:43 | PDD rıda güncelliyormusun sen |
| 31 | 16:43 | Güvenlik riski varmı ona göre commit atalım |
| 32 | 16:49 | PDD de commite girecek değil mi hoca bunu kontrol edicek |
| 33 | 16:52 | Evet, GitHub'a gönder |
| 34 | 16:56 | Gereksiz mi |
| 35 | 16:56 | Sil |
| 36 | 16:56 | Simdi entegre olmayı bekleyen başka birşey varmı |
| 37 | 16:57 | Evet, kuralları yayınla ondan sonra denemesini yapıcaz |
| 38 | 17:00 | Bunun için logo ve isim bulduk mu |
| 39 | 17:00 | bana logo için bir promt ver arka planı boş olan güzel bir logo bulayım |
| 40 | 17:06 | Logo bu profesyonelce entegre et |
| 41 | 17:11 | Evet, güvenlik taramasını yapıp commit at |

## 2026-12-12 — Proje klasörünün taşınması, giriş sayfası

O günün commit’leri: `b7b6b3d` Giriş ekranı: PDD prompt dokümanı, şifre sıfırlama ve widget testleri

| # | Saat | Komut |
|---|---|---|
| 42 | 08:30 | En son nerede kaldık ve yapacaktık |
| 43 | 08:31 | Commit ve push işlemini yap şimdi ondan sonra devam edelim |
| 44 | 08:37 | Ondan önce Projeyi DersProjeleri klasörüne taşı sonra devam edelim |
| 45 | 08:42 | taşımayı yaptın mı |
| 46 | 08:56 | Kopya bitince eski klasörü sil |
| 47 | 10:29 | Şimdi yavaş yavaş kodlamaya geçelim PDD yi profesyonel şekilde türkçe promtlar ile yazdırmalıyı , Giriş sayfasından başlayalım |
| 48 | 10:32 | [terminalde çalıştırılan komut: rm -rf ~/Desktop/Mobil/MobilDersProjesi] |
| 49 | 10:32 | Evet, commit at |

## 2026-12-13 — Giriş/kayıt şartnamelerinin ayrıntılandırılması, iOS derleme

O günün commit’leri: `8804dec` Giriş ve kayıt ekranları: ayrıntılı PDD şartnameleri ve uygulama güncellemesi

| # | Saat | Komut |
|---|---|---|
| 50 | 13:23 | promtalarımız çok sade olmuş detayları hiç yok hiç detaylandırdığında detaya göre uygulamayıda güncelle promta göre |
| 51 | 13:28 | Kayıt promptunu yaz |
| 52 | 13:34 | Evet, commit at |
| 53 | 13:36 | GitHub'a gönder |
| 54 | 13:38 | ios versionu düzenle : [terminal hata çıktısı yapıştırıldı] şöyle bir hata var |
| 55 | 13:51 | [terminal hata çıktısı yapıştırıldı] hata var |

## 2026-12-17 — Gereksinim kararları, referans veriler

| # | Saat | Komut |
|---|---|---|
| 56 | 16:01 | Şimdi devam edelim proje üzerinde çalışmaya şimdi ne yapıyoruz |
| 57 | 16:03 | Dokümanlardan başlayalım ve artık commit pushu burdan yapmayalım ben diğer ide den yapacam |
| 58 | 16:07 | Tek tek konuşalım |
| 59 | 16:07 | Evet kesinlikle foto eklesin |
| 60 | 16:08 | Evet, mesajlaşma olsun çok profsyonel olsun ayrıca ses göndermede olsun |
| 61 | 16:10 | Evet, misafir sonra olsun |
| 62 | 16:11 | Evet, doğrudan buluşma da olsun |
| 63 | 16:11 | Evet, 60 gün olsun |
| 64 | 16:11 | Malatya olsun |
| 65 | 16:12 | Bulan Var olsun |
| 66 | 16:16 | Daha bağlamadım storageyi ama sen gerekli işlemleri yap o sonra |
| 67 | 16:20 | Referans veriler |
| 68 | 16:30 | Yayınla |
| 69 | 16:37 | Sonraki modül |

## 2026-12-19 — Gezinti, alt çubuk, ilanlar, talep ve teslim

O günün commit’leri: `a0fae15` Referans veriler, ilanlar, rol bazlı gezinti: PDD şartnameleri, kod ve testler; `5e14f9d` Alt gezinme çubuğu yüzen biçime alındı; PDD dokümanları güncellendi; `e32aecc` Items kuralları ve dizinleri yayınlandı; PDD dokümanları güncellendi; `2723281` claims-handover: modül dokümanı ve prompt (PDD), veri tasarımı güncellemesi; `7a155a8` claims-handover: eşleşme, sahiplik talebi ve teslim (kod, kurallar, 118 test, PDD kayıtları)

| # | Saat | Komut |
|---|---|---|
| 70 | 11:22 | Şimdi dur ben bir commit ve push işlemi yapıcam aynı projeyi intelşij ide de açtım commit push işlemini ordan yapıcam burdayız şuan |
| 71 | 11:23 | Şimdi ne yapacam nasıl yapıcam onu anlat bana ve güvenlik açığı kesinlikle olmamalı proje çünkü public |
| 72 | 11:25 | şimdi burdayım nasıl yapacağımı anlat bana |
| 73 | 11:26 | böyle şuanda |
| 74 | 11:27 | böyle şuan |
| 75 | 11:28 | şöylede bir seçenek çıktı |
| 76 | 11:29 | giriş olmasın sonra commit push işlemini yapan intelijj gibi görünüt |
| 77 | 11:29 | işlem sanırım olmadı yoksa |
| 78 | 11:30 | tmm intelijden yapalım |
| 79 | 11:32 | seçenek bu |
| 80 | 11:32 | ama erişim sağladığı yere bakarmısın doğrumu acaba |
| 81 | 11:33 | terminalden yapalım direkt ozamn |
| 82 | 11:37 | Şimdi projeyi run ediyorum bakalım nasıl görünüyor |
| 83 | 11:52 | Şimdi öncelikle bottomappi zeminden yukarı kaldırıyorsun ve şık bir bottomappbar yapıyorsun |
| 84 | 11:55 | Şimdi ilk önce şık bir bottomapp bar yap ilk işin olrak |
| 85 | 11:56 | PDD yi de güncelle bu son değişiklikten sonra sistemimizi biliyormusun yoksa |
| 86 | 11:58 | Şimdi projemizi okurmusun ilk önce |
| 87 | 11:58 | PDD mantığımızı gördün mü |
| 88 | 12:01 | 📱 Proje Duyurusu: Flutter ile Mobil Uygulama Geliştirme – Prompt Driven Development (PDD) Arkadaşlar merhaba, Dönem projesi kapsamında, modern mobil uygulama geliştirme süreçlerini deneyimleyebileceğimiz, Flutter teknolojisini kullanarak gerçek bir mobil uygulama geliştireceğimiz bir çalışma gerçekleştireceğiz. Ancak bu projenin en önemli özelliği, uygulamayı yalnızca geleneksel yazılım geliştirme yöntemleriyle değil, PDD (Prompt Driven Development) yaklaşımıyla geliştirecek olmamızdır.PDD yaklaşımında temel amaç, yazılım geliştirme sürecini yapay zekâya verilen rastgele komutlarla yürütmek yerine, önceden tanımlanmış, dokümante edilmiş ve belirli standartlara bağlanmış gereksinimler üzerinden yönetmektir. Bu doğrultuda projenin analiz, tasarım, veri modeli, ekranlar, iş kuralları ve teknik gereksinimleri detaylı bir şekilde dokümante edilecek; oluşturulan bu dokümanlar yapay zekâya verilecek prompt'ların temelini oluşturacaktır. Amacımız yalnızca çalışan bir mobil uygulama geliştirmek değil, aynı zamanda deneyimlemektir. 1. Projenin Teknolojik Altyapısı Proje kapsamında aşağıdaki teknolojiler ve mimari bileşenlerin kullanılması beklenmektedir: * Flutter * Dart * Android veya iOS (isteğe bağlı olarak her ikisi) * Firebase veya uzaktan erişilebilir (Remote) bir backend servisi * Firebase Firestore, ilişkisel veritabanı veya uygun bir remote veri kaynağı * Kullanıcı kimlik doğrulama mekanizması * Yetkilendirme mekanizması * PDD (Prompt Driven Development) * Markdown (.md) veya Text (.txt) Kullanılacak backend ve veritabanı teknolojisi proje ihtiyaçlarına göre belirlenebilir. Ancak uygulamanın yalnızca yerel cihaz üzerinde çalışan bir yapı olmaması, online olarak bir backend veya bulut servisiyle haberleşmesi gerekmektedir. 2. Proje Gereksinimleri Geliştirilecek mobil uygulamanın aşağıdaki temel kriterleri karşılaması beklenmektedir. 1. Veri Modeli ve Veritabanı Tasarımı Projede en az bulunmalıdır. Bu gereksinim, uygulamanın basit bir veri giriş-çıkış uygulaması olmaktan çıkarılarak gerçek bir iş senaryosuna dayanan, kapsamlı bir veri modeline sahip olmasını hedeflemektedir. Beklentiler: * En az 15 tablo veya koleksiyon tasarlanması * Veri modellerinin ve alanlarının tanımlanması * Tablolar veya koleksiyonlar arasındaki ilişkilerin belirlenmesi * Veri bütünlüğünün ve tutarlılığının gözetilmesi * Uygulamanın ihtiyaçlarına uygun CRUD işlemlerinin geliştirilmesi * Veri modelinin PDD dokümanlarında tanımlanması Firebase gibi ilişkisel olmayan veritabanları tercih edildiğinde, tablo kavramı yerine koleksiyon ve doküman yapıları kullanılabilir. Burada önemli olan yalnızca 15 adet tablo oluşturmak değil, bu veri yapılarının uygulamanın işlevsel gereksinimleriyle anlamlı bir ilişki içerisinde olmasıdır. 2. Mobil Ekranlar ve Kullanıcı Arayüzü Geliştirilecek uygulamada en az bulunmalıdır. Ekranların uygulamanın iş süreçlerini karşılayacak şekilde tasarlanması ve kullanıcı deneyiminin gözetilmesi beklenmektedir. Örnek ekran türleri: * Login ve Register ekranları * Ana sayfa (Dashboard) * Kullanıcı profil ekranı * Kullanıcı ve rol yönetimi ekranları * Listeleme ve detay ekranları * Veri oluşturma ve güncelleme ekranları * Arama ve filtreleme ekranları * Bildirim ekranı * Ayarlar ekranı * Raporlama veya istatistik ekranları Beklentiler: * En az 15 farklı ekran geliştirilmesi * Ekranlar arasında anlamlı navigasyon akışının oluşturulması * API veya backend entegrasyonlarının gerçekleştirilmesi * Loading, Error ve Empty State durumlarının ele alınması * Farklı ekran boyutlarına uygun responsive tasarım yaklaşımının benimsenmesi * Kullanıcı deneyimine (UX) ve görsel tasarıma önem verilmesi 3. Online Çalışma ve Backend Entegrasyonu Geliştirilecek mobil uygulama online olarak çalışmalıdır. Uygulama verilerinin merkezi bir backend veya bulut servisi üzerinden yönetilmesi beklenmektedir. Bu kapsamda: * Firebase veya Remote Backend kullanılabilir. * Kullanıcı işlemleri backend ile haberleşmelidir. * Veri oluşturma, okuma, güncelleme ve silme işlemleri online olarak gerçekleştirilmelidir. * Kullanıcıya ait veriler merkezi bir veri kaynağında tutulmalıdır. * Backend ile mobil uygulama arasındaki iletişim uygun güvenlik standartlarına göre gerçekleştirilmelidir. Önemli olan, uygulamanın yalnızca mock data veya statik verilerle çalışmaması ve gerçek bir backend entegrasyonuna sahip olmasıdır. 4. Authentication ve Authorization Projede kullanıcı kimlik doğrulama ve yetkilendirme mekanizmalarının bulunması zorunludur. * Kullanıcı kayıt işlemleri * Kullanıcı giriş ve çıkış işlemleri * Oturum yönetimi * Kullanıcı kimlik bilgilerinin güvenli şekilde yönetilmesi * Yetkisiz kullanıcıların uygulama içerisindeki korumalı alanlara erişiminin engellenmesi * Kullanıcıların rollerine göre erişim haklarının belirlenmesi * Ekran ve modül bazında erişim kontrolü * İşlem bazında yetkilendirme (Create, Read, Update, Delete) * Yetkisiz işlemlerin engellenmesi * Yetkilendirme kurallarının backend tarafında da uygulanması Burada özellikle dikkat edilmesi gereken nokta, yalnızca mobil uygulamada buton veya ekran gizleyerek yetkilendirme yapılmamasıdır. Güvenlik kontrollerinin backend veya ilgili bulut servisinin güvenlik kuralları üzerinde de uygulanması gerekmektedir. 5. Çoklu Rol Mekanizması (Multi-Role Management) Uygulamada birden fazla kullanıcı rolü bulunmalıdır. Örneğin: * Sistemin genel yönetiminden sorumlu kullanıcı. * Belirli modülleri veya operasyonları yönetebilen kullanıcı. * Kendisine tanımlanan standart işlemleri gerçekleştirebilen kullanıcı. * Sistemdeki belirli verileri yalnızca görüntüleyebilen kullanıcı. Bu roller örnek olarak verilmiştir. Geliştirilecek projenin iş senaryosuna göre farklı roller tanımlanabilir. Beklentiler: * Birden fazla kullanıcı rolünün tanımlanması * Her rol için farklı erişim yetkilerinin belirlenmesi * Kullanıcıların rollerine göre farklı ekran veya menüler görmesi * İşlem bazında yetkilendirme yapılması * Rol ve yetki yönetiminin merkezi bir yapı üzerinden gerçekleştirilmesi 6. Android veya iOS Platform Desteği Geliştirilen uygulamanın en az bir mobil platformda çalışır durumda olması beklenmektedir. * Android veya iOS platformlarından en az biri hedeflenmelidir. * Uygulama gerçek cihazda veya uygun bir emülatörde çalıştırılabilmelidir. * Mobil cihazların ekran boyutları ve kullanım alışkanlıkları dikkate alınmalıdır. * Uygulamanın temel fonksiyonları hedef platformda sorunsuz çalışmalıdır. Her iki platformu desteklemek zorunlu değildir. Ancak Flutter'ın çoklu platform geliştirme avantajından yararlanılarak her iki platformun da desteklenmesi teşvik edilmektedir. 3. En Önemli Gereksinim: PDD (Prompt Driven Development) Bu projenin en önemli ve diğer gereksinimlerden ayrılan noktası PDD yaklaşımının uygulanmasıdır. Yapay zekâ destekli yazılım geliştirme araçlarının yaygınlaşmasıyla birlikte kod üretmek artık çok daha kolay hâle gelmiştir. Ancak yalnızca yapay zekâya komutlar vererek geliştirilen projelerde zaman içerisinde gereksinimlerin unutulması, mimari tutarsızlıklar, farklı modüllerin birbiriyle uyumsuz çalışması ve beklenmeyen kod değişiklikleri gibi problemler ortaya çıkabilmektedir. PDD yaklaşımında bu problemlerin önüne geçebilmek için yapay zekâya verilecek komutların belirli bir dokümantasyon ve gereksinim yönetimi sürecine dayanması hedeflenmektedir. PDD kapsamında oluşturulması beklenen dokümanlar Proje içerisinde yapay zekâya verilecek prompt'ları içeren, düzenli ve sürdürülebilir bir dokümantasyon yapısı oluşturulmalıdır. Bu dokümanlar Markdown (.md) veya Text (.txt) formatında hazırlanabilir. Örnek dokümantasyon yapısı: project/ │ ├── docs/ │ ├── 01-project-overview.md │ ├── 02-functional-requirements.md │ ├── 03-technical-architecture.md │ ├── 04-database-design.md │ ├── 05-ui-ux-guidelines.md │ ├── 06-authentication-authorization.md │ │ │ ├── modules/ │ │ ├── user-management.md │ │ ├── role-management.md │ │ ├── dashboard.md │ │ ├── notification.md │ │ └── reporting.md │ │ │ └── prompts/ │ ├── project-setup.md │ ├── database-implementation.md │ ├── authentication.md │ ├── user-management.md │ └── testing.md │ ├── lib/ │ ├── core/ │ ├── models/ │ ├── services/ │ ├── repositories/ │ ├── providers/ │ ├── screens/ │ └── widgets/ │ └── ... Bu yapı örnek olarak verilmiştir. Projenin büyüklüğüne ve mimarisine göre farklı bir dokümantasyon organizasyonu tercih edilebilir.Prompt dokümanlarında neler bulunmalı? Hazırlanacak prompt dokümanlarının yalnızca "Bana bir login ekranı oluştur" gibi basit komutlardan oluşması beklenmemektedir. Her modül veya özellik için mümkün olduğunca detaylı gereksinimler tanımlanmalıdır. Örneğin bir kullanıcı yönetimi modülü için: * Modülün amacı ve kapsamı * Kullanılacak veri modelleri * Veritabanı tabloları veya koleksiyonları * Ekranların tasarım ve davranışları * Kullanıcı işlemleri ve iş kuralları * API veya backend iletişim detayları * Authentication ve Authorization gereksinimleri * Hata yönetimi ve validasyon kuralları * Diğer modüllerle ilişkiler * Beklenen test senaryoları * Kodlama standartları ve mimari kurallar Yapay zekâya bu bilgiler sağlanarak geliştirme yapılması hedeflenmektedir.PDD yaklaşımının temel hedefleri Bu dokümantasyon çalışmasının birkaç önemli amacı bulunmaktadır: Yapay zekâya hangi aşamada, hangi komutların verildiğinin kayıt altına alınması. Projenin fonksiyonel ve teknik gereksinimlerinin açık şekilde tanımlanması. Farklı modüllerin aynı mimari ve kodlama standartlarına göre geliştirilmesinin sağlanması. Aynı dokümanlar kullanılarak benzer geliştirme çıktılarının elde edilebilmesi. Yapay zekânın belirsiz yorumlar yapmasını azaltarak daha öngörülebilir ve kontrollü çıktılar üretmesinin sağlanması. Projeye yeni özellikler eklendiğinde mevcut mimarinin ve gereksinimlerin korunabilmesi. Gereksinimlerden prompt'lara, prompt'lardan kodlara ve testlere kadar geliştirme sürecinin takip edilebilmesi. Burada önemli bir nokta: PDD, yapay zekânın her zaman aynı veya hatasız kodu üreteceği anlamına gelmez. Amacımız belirsizliği azaltmak, çıktıları kontrol edilebilir hâle getirmek ve geliştirme sürecini dokümantasyon üzerinden yönetmektir. 4. Proje Geliştirme Yaklaşımı Projenin geliştirilmesi sırasında aşağıdaki adımların izlenmesi önerilmektedir: Geliştirilecek mobil uygulamanın konusunun ve temel iş ihtiyaçlarının belirlenmesi. Fonksiyonel ve teknik gereksinimlerin hazırlanması. En az 15 tablo veya koleksiyonun ve ilişkilerinin tanımlanması. En az 15 ekranın ve kullanıcı akışlarının tasarlanması. Modül ve özellik bazında AI prompt dokümanlarının oluşturulması. Hazırlanan dokümanlar referans alınarak Flutter uygulamasının geliştirilmesi. Backend, Authentication, Authorization ve çoklu rol mekanizmalarının tamamlanması. Geliştirilen ekranların, iş kurallarının ve kullanıcı senaryolarının test edilmesi. Uygulamanın Android veya iOS platformunda çalışır hâle getirilmesi. 5. Projenin Nihai Hedefi Proje tamamlandığında aşağıdaki kriterleri karşılayan, gerçek bir mobil uygulama ortaya çıkarılması hedeflenmektedir: * Flutter ile geliştirilmiş çalışan bir mobil uygulama * En az 15 tablo veya veri koleksiyonu * En az 15 farklı mobil ekran * Online çalışan bir backend entegrasyonu * Authentication ve Authorization altyapısı * Birden fazla kullanıcı rolünü destekleyen yetkilendirme mekanizması * Android veya iOS platformunda çalışan uygulama * Projenin analiz, mimari ve modül gereksinimlerini içeren kapsamlı PDD dokümantasyonu * Yapay zekâya verilen prompt'ların takip edilebildiği düzenli bir doküman yapısı 6. Proje Kapsamında Kazanılması Hedeflenen Yetkinlikler Bu çalışma sayesinde: * Flutter ve Dart ile mobil uygulama geliştirme, * Mobil uygulama mimarisi tasarlama, * Veritabanı modelleme ve veri yönetimi, * Backend ve bulut servisleriyle entegrasyon, * Authentication ve Authorization mekanizmaları, * Çoklu rol ve yetki yönetimi, * Mobil UI/UX tasarımı, * Yapay zekâ destekli yazılım geliştirme, * Prompt Engineering ve PDD yaklaşımı, * Gereksinim analizi ve teknik dokümantasyon, * Yapay zekâ çıktılarının doğrulanması ve yönetilmesi gibi güncel yazılım geliştirme yetkinliklerinin kazanılması hedeflenmektedir.7. Beklentiler ve Çalışma Yaklaşımı Bu projede en önemli beklentimiz, yalnızca yapay zekâya komut vererek bir uygulama ortaya çıkarmak değil, Bu nedenle PDD dokümanları projenin tamamlayıcı bir unsuru değil, doğrudan geliştirme sürecinin temel parçalarından biri olarak değerlendirilmelidir. Geliştirme sürecinde: * Önce gereksinimler netleştirilmeli, sonra kod üretimine geçilmelidir. * Her modülün prompt dokümanı ilgili modülün kapsamını açıkça tanımlamalıdır. * Yapay zekâ tarafından üretilen kodlar mutlaka incelenmeli ve test edilmelidir. * Mevcut mimariyi etkileyen değişikliklerde ilgili dokümanlar güncellenmelidir. * Prompt dokümanları ile uygulamanın gerçek durumu arasında tutarlılık korunmalıdır. * Proje boyunca kullanılan prompt'lar ve bunların geliştirme sürecindeki etkileri takip edilebilir olmalıdır. HER BİR ÖĞRENCİNİN PROJESİNİ 10 ARALIK PERŞEMBE 23:59'A KADAR BELİRLEMESİ VE İLGİLİ BİLGİLERİNİ EKTE YER ALAN EXCEL'E GİRMESİ GEREKMEKTEDİR. BU BİLGİLER PROJENİZİN ADI, PROJENİZİN AÇIKLAMASI VE PROJENİZ İÇİN AÇTIĞINIZ GITHUB REPOSUNUN LİNKİNİ İÇERMEKTEDİR. Bu projede hedefimiz, sadece Flutter ile bir mobil uygulama geliştirmek değil; PDD yaklaşımını benimseyerek yapay zekâ destekli yazılım geliştirme süreçlerinde yeni bir deneyim kazanmaktır. Hep birlikte ortaya güzel, kapsamlı ve gerçek hayatta kullanılabilecek mobil projeler çıkarmak dileğiyle. Herkese şimdiden başarılar! 🚀proje bu düzende bu mantıkta devam edecek iyice analiz et devam edelim [hocanın proje duyurusu yapıştırıldı] |
| 89 | 12:03 | önerdiğin sıra ile devam edelim bizim PDD yide güncellmeyi unutmuyorsun |
| 90 | 12:07 | Kodlamaya başla |

## 2026-12-20 — Arayüz tasarımı, açılış ekranı, misafir modu

O günün commit’leri: `55e3096` ui: görsel tasarım sistemi, açılış ekranı ve marka arka planı (PDD kayıtlarıyla); `c9b53a1` ui: misafir modu, ana sayfa/İlanlar/Teslim noktaları yeniden tasarımı, animasyonlar (PDD kayıtlarıyla)

| # | Saat | Komut |
|---|---|---|
| 91 | 15:03 | Şimdilik hayır |
| 92 | 15:08 | Şimdi arayüzü güzelleştirecez biraz güzelleştirme yaparken PDD ı güncellemeyi unutma şuan çok kötü duruyor arayüz sendeyiz |
| 93 | 15:15 | Uygulama ilk açıldığında beyaz bir sayfa açılıyor ya o beyaz sayfanın üstünde ortada uygulamanın logosu üstünde uygulamanın ismi alttada bir tane yatay bir dolum barı olsun (kişi uygulamaya girdiğinde uygulamanın içine girmeden önce 1 sayfa tek görsün bu tarifini yaptığım sayfa ondan sonra uygulamanın içine girsin) gerekli düzeltmeleri yap PDD ı güncelle |
| 94 | 15:18 | ara yüzde neyi değiştirdin şimdi renklerde vs |
| 95 | 15:18 | baştan run mı edeyim |
| 96 | 15:27 | Şimdi arka planı beyaz olsun ve sol üstte de güzel uyumlu çeyrek daire olsun şık bir renk ile bu giriş sayfasında da yükleme sayfasında da olsun tasarım tutarlı olsun PDD ı da güncelle |
| 97 | 15:29 | uygulamanın sayfalarında görünmüyor ve tek renk olsun bu arada |
| 98 | 15:43 | Sayfa şuan böyle sağ üstteki çeyrek airede biraz daha büyük olsun birazda gölgeli blurlu olsun |
| 99 | 15:45 | Ama biz sayfa beyaz olsun dedik hala siyah arka plan var |
| 100 | 15:46 | Bu sol üstteki renk çok kesikin birazdaha yumuşat profesyonel yap olmaz mı |
| 101 | 18:48 | tüm değişiklikleri commite sonra pushla |
| 102 | 18:54 | Şimdi şıklık animasyonalrı ekletiyoruz bottomapp bar kısımınıda çok profesyonel yapıyorsun ordan sonra ilerliyoruz PDD yi güncellemeyi unutma |
| 103 | 19:15 | Şimdi uygulamada kaç kullanıcı tipi var söylermisin |
| 104 | 19:18 | Şimdi ilk önce İzleyici modunda uygulamayı autorazitona çevirelim kişi uygulamayı ilk indirdiğinde hemen login sayfası ile karşılaşmasın direkt uygulamaya girsin ilk önce bunu yapalım sonra devam edelim adım adım PDD güncelle |
| 105 | 19:24 | Yayınla |
| 106 | 19:26 | Şimdi ana sayfadan başlıyoruz sayfayı çok profesyonel yap ve hiçbir şey sıradan durmasın sendeyiz |
| 107 | 19:36 | Aramıza katıl için sağ üste bir ikon koy o şekilde kişi giriş veya kayıt yapsın ilk önce kişi ana sayfayı açında aramıza katıl yazısı ikon üstüne gidip kapansın animasyonlu şekilde sendeyiz. |
| 108 | 19:42 | Bak ben böyle istemedim ikonun solunda sağa doğru kayan bir aramıza katıl yazısı sadece ve o yazı kayıp olduğunda ikonunda rengi değişsin güzel bir şekilde |
| 109 | 19:49 | Şimdi ilan sayfasını güncelle aynı profesyonellikte canlı renkler ile sendeyiz çok profesyonel olsun kaptan sendeyiz PDD ıda uygun şekilde güncelle |
| 110 | 19:55 | animasyonalar gelmemiş |
| 111 | 19:57 | Şöyle yapalım misafir olan kişide bottom appbar olmasın profili kaldır ilanlarada kişi input alanına bastığında gitsin profesyonelce PDD yide güncelle |
| 112 | 20:00 | Aramıza katıl bottom sheetide çok şık ve güzel olsun uygulamanın logosu vs de olsun ayrıca appbar başlıkları çok küçük biraz büyük |
| 113 | 20:03 | Teslim noktaları sayfasınıda güzel yap |
| 114 | 20:07 | Şimdi tüm değişiklikleri commitle sonra pushla |

## 2026-12-21 — Kullanıcı rolü yolculuğu, konum, fotoğraf

O günün commit’leri: `b193dff` user rolü yolculuğu (adım 1-7), misafir incelemesi, konum çalışması ve PDD kayıtları

| # | Saat | Komut |
|---|---|---|
| 115 | 07:31 | şimdi misafir girişini tekrar gözden geçir incele animasyonu sayfaları filtresi herşey doğru ve mantıklı olmalı gereksiz tekrarda olmamalı sendeyiz pdd güncelle |
| 116 | 11:45 | Şimdi login ekranındaKayıp Eşya Takip diyor logonun altıda sen onu uygulamanın ismi ile değiştir |
| 117 | 11:49 | Şimdi diğer kullanıcı üzerinden gidelim hangi kullanıcı üstünden gidelim şimdi |
| 118 | 11:50 | Tmm normal kullanıcı ile başlayalım adım adım sorunsuz şekilde devam edelim |
| 119 | 11:54 | Adım 2'ye geç |
| 120 | 11:57 | Şimdi projeye konum bilgiside ekle ona göre kişi konumu paylaşsın takip edebilsin |
| 121 | 12:08 | Adım 3'e geç |
| 122 | 12:12 | Adım 4'e geç |
| 123 | 12:20 | kamera belge erişimide ekle kişi görsel vs yüklediğine ilana buna ihityacı olacak eklet |
| 124 | 13:30 | Yayınla |
| 125 | 13:30 | Adım 5'e geç |
| 126 | 13:32 | Adım 6'ya geç |
| 127 | 13:35 | Adım 7'ye geç |
| 128 | 13:36 | Commit + push |

## 2026-12-23 — Mesajlaşma, bildirim, sesli mesaj

O günün commit’leri: `3eb611c` mesajlaşma, bildirimler, sesli mesaj, şikayetler ve ekran yenilemeleri

| # | Saat | Komut |
|---|---|---|
| 129 | 10:47 | Şimdi devam ediyoruz neleri yaptık ve daha neleri ekletmeliyiz adım adım ilerliyelim sırada ne var |
| 130 | 10:48 | Mesajlaşmaya başla |
| 131 | 10:55 | Yayınla |
| 132 | 10:56 | M-2 bildirimler |
| 133 | 11:04 | Yayınla |
| 134 | 11:05 | M-3 sesli mesaj |
| 135 | 11:18 | Şimdi şu şekilde mesajlaşma sayfası çok profesyonel olmalı bizim main_app projesinde dm sayfası tasarımını kullanabilirsin güzel bir şekilde düzenlemeni yap sonra diğer işlere yoğunlaşalım profesyonelce |
| 136 | 11:30 | Yayınla ve geç |
| 137 | 11:47 | Yayınla |
| 138 | 11:49 | Ekranları yenile |
| 139 | 13:43 | Commit + push |
| 140 | 17:21 | Şimdilik kalsın |

## 2026-12-24 — Yönetim modülü, profil, ekran yenilemeleri

O günün commit’leri: `450e5e3` yönetim A-1: kullanıcı listesi, rol atama, engelleme ve işlem günlüğü kaydı; `5b3e9c9` yönetim A-2: işlem günlüğü ekranı; `2305136` yönetim A-3 ve A-4: uygulama ayarları, rol bazında menüler; `fada427` profil düzenleme, kimlik ve tanım ekranlarının yenilenmesi, görünüm düzeltmeleri

| # | Saat | Komut |
|---|---|---|
| 141 | 07:35 | Kaldığımız yerden devam edelim şimdi |
| 142 | 07:45 | Yayınla |
| 143 | 07:48 | Commit + push |
| 144 | 07:48 | A-2'ye geç |
| 145 | 07:50 | Commit + push |
| 146 | 07:50 | A-3'e geç |
| 147 | 07:58 | Yayınla |
| 148 | 07:58 | A-4'e geç |
| 149 | 08:08 | Yayınla |
| 150 | 08:09 | Commit + push |
| 151 | 08:10 | Profile geç |
| 152 | 08:14 | Şimdilik bekle |
| 153 | 08:15 | şimdi bakmadığımız nereler kaldı çok profesyonel yapmalıyız |
| 154 | 08:15 | Giriş ve kayıttan başla |
| 155 | 08:17 | Tanımlar ekranına geç |
| 156 | 08:19 | Simulatörde göster |
| 157 | 08:47 | Giriş yaptım |
| 158 | 08:48 | Önce görünümü düzelt |
| 159 | 09:09 | Yayınla ve push'la |

## 2026-12-25 — Eksik analizi ve aşama 1–9

| # | Saat | Komut |
|---|---|---|
| 160 | 08:58 | Sonraya bırak |
| 161 | 11:50 | Projemizi oku PDD mantığı ile yapıyorız iyice incele sonra ekikleri incele aşama aşama ilerliyelim |
| 162 | 11:53 | İşlemlerini yaparken pdd yi de güncellemeyi unutma hiyerarşiye de dikkat aşama 1 den başlayalım |
| 163 | 12:43 | Do step 2, then stop: Tarih aralığı filtresi |
| 164 | 12:49 | Do step 3, then stop: Moderatör işlem günlüğü (kural değişikliği de gerekir) |
| 165 | 12:55 | Kuralı yayınla |
| 166 | 12:57 | Do step 4, then stop: Süresi dolan ilanı yenileme ve sayfalama |
| 167 | 13:01 | Kuralı yayınla |
| 168 | 13:03 | Do step 5, then stop: Telefon paylaşımı, istenirse favoriler |
| 169 | 13:09 | Kuralı yayınla |
| 170 | 13:10 | Do step 6, then stop: Kapanış: kural testleri, cihazda uçtan uca deneme, dokümanları eşitleme |
| 171 | 13:45 | Kuralı yayınla |
| 172 | 13:46 | diğer adımlara geçelim |
| 173 | 13:47 | Aşama 7'ye başla |
| 174 | 15:38 | Do step 8, then stop: Favoriler, moderatörün günlük okuması, veri tarafında sayfalama |
| 175 | 15:52 | Uygulama ilk açılıdğında ikonun üstündeki bulan var yazısının fontunu büyüt ilgili düzenlemeyi PDD de güncelle gerekiyorsa tabi |
| 176 | 16:44 | Yayınla |
| 177 | 17:01 | Do step 9, then stop: Gerçek veri: teslim noktaları, mahalleler, ilçe doğrulaması |
| 178 | 17:20 | Sırada ne var |
| 179 | 17:22 | Evet indir ama yanlızca malatya ili için yapıyoruz bu uygulamayı sendeyiz |

## 2026-12-26 — İnceleme ve görünüm yenilemesi

O günün commit’leri: `355402a` istatistik, favoriler, telefon paylaşımı, sayfalama ve kural testleri

| # | Saat | Komut |
|---|---|---|
| 180 | 07:06 | Şimdi tüm değişiklikleri incele sonra pushla |
| 181 | 07:17 | şimdi güncellmi her şey |
| 182 | 07:56 | Şimdi sayfaları güzelleştir bottomappaberı çok şık yap tasarımı baştan sona inceşe ve gerekli düzenlemeleri gerçekleştir ve PDD yide güncellle sendeyiz |

## 2026-12-28 — Aşama 10–13, canlı veri, yönetici ataması

O günün commit’leri: `1d475ff` görünüm yenilemesi, teslim hazırlığı ve doküman güncellemesi

| # | Saat | Komut |
|---|---|---|
| 183 | 07:36 | Do step 10, then stop: Teslim hazırlığı: doküman güncelliği ve gerçek cihaz denemesi |
| 184 | 07:55 | Sorun yok ilan vermek için gerekli yüklemeleri yap yönetici tarafında sadece malatya ili ve ilçeleri için yaptığımızı unutma kategorileride eklet sorunsuz bir şekilde PDD yide unutma sendeyiz |
| 185 | 08:16 | Şuan kullanıcı hesabındayım varsayılanları göremedim sen yapamazmısın |
| 186 | 08:18 | Yönetici yap |
| 187 | 08:21 | commit at ve GitHub'a gönder |
| 188 | 08:27 | Şimdi eksik kalan işler üzerine ilerliyelm |
| 189 | 08:27 | Do step 11, then stop: Moderatör yayındaki ilanı gerekçeyle kaldırabilsin |
| 190 | 09:08 | Yayınla |
| 191 | 09:08 | [terminalde çalıştırılan komut: firebase deploy --only firestore:rules --project mobilders-app] |
| 192 | 09:15 | Aşama 12'ye geç |
| 193 | 10:36 | Do step 13, then stop: Sesli mesaj uyarısı: sohbet şikayeti ya da metnin düzeltilmesi |

## 2026-12-29 — Sohbet şikayeti yayını, aşama 14

| # | Saat | Komut |
|---|---|---|
| 194 | 21:50 | Yayınla |
| 195 | 21:51 | [terminalde çalıştırılan komut: firebase deploy --only firestore:rules --project mobilders-app] |
| 196 | 21:51 | 14. adımı yap 15 e karışma |

## 2026-12-30 — KVKK, gerçek cihaza kurulum

O günün commit’leri: `546432e` moderatör kaldırma, çevrimdışı uyarısı, sohbet şikayeti, KVKK metni ve konum saklama süresi

| # | Saat | Komut |
|---|---|---|
| 197 | 18:05 | Aşama 14 ü yap similatör ile deneme |
| 198 | 18:19 | Benim yapabileceğim bir şey varmı firebase tarafında vs başka bir yerde uygulamanın bitmesi için ve eksik kalan yer varsa |
| 199 | 18:30 | telefon bağlı zaten kablo ile sen kablo ile run et bağla |
| 200 | 18:42 | commit at ve GitHub'a gönder |
| 201 | 18:47 | telefona kuruldu ne yapayım |

## 2026-12-31 — Aşama 16–20: beş yeni özellik

| # | Saat | Komut |
|---|---|---|
| 202 | 19:27 | Şimdi başka ekletebileceğimiz bir şey varmı |
| 203 | 19:28 | Sırası ile hepsini yapalım |
| 204 | 19:46 | Yayınla ve kur |
| 205 | 21:04 | commit at ve GitHub'a gönder |

## 2027-01-02 — Yönerge karşılaştırması ve PDD tamamlama

| # | Saat | Komut |
|---|---|---|
| 206 | 08:15 | Uygulamada hocanın istediği herşeyi hal ettik mi |
| 207 | 08:24 | [hocanın proje duyurusu yapıştırıldı] |
| 208 | 08:29 | PDD eksiklerini tamamla |

## Komut verilmeyen günlerdeki commit’ler

- 2027-01-01: `4676fd3` hesap silme, teslim kodu, kayıtlı arama, ilan paylaşma ve harita görünümü

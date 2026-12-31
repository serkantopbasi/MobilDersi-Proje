/// KVKK aydınlatma metni (docs/modules/privacy.md §1).
/// Uygulamanın gerçek davranışını anlatır; davranış değişirse güncellenir.
const privacyTitle = 'KVKK Aydınlatma Metni';

const privacySections = <(String, String)>[
  (
    'Veri sorumlusu',
    'Bulan Var, bir üniversite ders projesidir. Kişisel verilerinizden '
        'proje ekibi sorumludur; başvurularınızı uygulama yöneticisine iletin.',
  ),
  (
    'Hangi veriler işlenir',
    '• Hesap: ad soyad, e-posta, rol; isterseniz ilçe ve cep telefonu.\n'
        '• İlan: metin, tarih, ilçe/mahalle, fotoğraflar ve isterseniz '
        'yaklaşık (~100 m) konum.\n'
        '• Teslim: talep metni, teslim planı ve isterseniz canlı konum.\n'
        '• İletişim: yazılı ve sesli mesajlar, şikayetler.\n'
        '• Güvenlik: yetkili işlemlerinin kaydı.\n'
        'Şifreniz uygulama veritabanında tutulmaz; kimlik doğrulamayı '
        'Firebase Authentication yapar.',
  ),
  (
    'Neden ve hangi hukuki sebeple',
    'Kayıp eşyaların sahibine ulaşması, teslimin güvenli yapılması ve kötüye '
        'kullanımın önlenmesi için. Dayanak KVKK m.5/2 (hizmetin kurulması ve '
        'yürütülmesi, meşru menfaat). Konum yalnız siz düğmeye basınca alınır; '
        'canlı paylaşım ayrıca onayınızı ister.',
  ),
  (
    'Kimler görür',
    '• Yayındaki ilan, fotoğrafları ve yaklaşık konumu: girişsiz ziyaretçiler '
        'dahil herkes.\n'
        '• Mesajlar: iki taraf. Biri şikayet ederse moderatör, şikayet açıkken '
        'okur ve dinler.\n'
        '• Telefon: yalnız izin verip paylaştığınızda teslimin diğer tarafı; '
        'ayrıca moderatör ve yönetici.\n'
        '• Canlı konum: yalnız teslimin diğer tarafı; moderatör göremez.',
  ),
  (
    'Nerede saklanır',
    'Veriler Google Firebase hizmetinde tutulur; sunucular Türkiye dışında '
        'bulunabilir. Harita açılınca görüntüler OpenStreetMap sunucularından '
        'istenir; bu sırada IP adresiniz onlara ulaşır.',
  ),
  (
    'Ne kadar saklanır',
    '• Canlı konum: en çok 60 dakika paylaşılır; durdurunca silinir. '
        'Bağlantı koparsa süre dolunca karşı tarafa kapanır ve teslim ekranı '
        'açıldığında ya da teslim kapanınca silinir.\n'
        '• İlan konumu: ilan kapatılınca, eşya iade edilince veya ilan '
        'kaldırılınca silinir.\n'
        '• Diğer veriler: hesabınızı Profil ekranından silene kadar saklanır. '
        'Geçmiş talep, teslim ve mesaj kayıtları karşı tarafta kalır.',
  ),
  (
    'Haklarınız (KVKK m.11)',
    'Verilerinizin işlenip işlenmediğini öğrenme, bilgi isteme, düzeltme, '
        'silme, aktarıldığı kişileri bilme, itiraz etme ve zararın giderilmesini '
        'isteme haklarınız vardır. Başvuru: uygulama yöneticisi.',
  ),
];

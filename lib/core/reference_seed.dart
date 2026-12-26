import '../models/reference_models.dart';
import 'neighborhood_seed.dart';
import 'turkish.dart';

/// Yüklenecek mahalleler (belge kimliği → kayıt). Yöneticinin aynı ilçeye elle
/// eklediği adlar [existing] içinde verilirse yinelenmez.
Map<String, Neighborhood> seedNeighborhoods([
  Iterable<Neighborhood> existing = const [],
]) {
  final taken = {for (final n in existing) (n.districtId, nameKey(n.name))};
  return {
    for (final MapEntry(key: district, value: names)
        in seedNeighborhoodNames.entries)
      for (final MapEntry(key: slug, value: name) in names.entries)
        if (!taken.contains((district, nameKey(name))))
          '$district-$slug': Neighborhood(
            name: name,
            districtId: district,
            isActive: true,
          ),
  };
}

/// Varsayılan referans veri. Kimlikler sabit ve ASCII'dir (idempotent yükleme).
/// Kaynaklar ve doğrulama tarihi: docs/modules/reference-data.md "Gerçek veri".
const seedCategories = <String, ItemCategory>{
  'cuzdan': ItemCategory(
    name: 'Cüzdan',
    icon: 'wallet',
    order: 1,
    isActive: true,
  ),
  'telefon': ItemCategory(
    name: 'Telefon',
    icon: 'phone',
    order: 2,
    isActive: true,
  ),
  'anahtar': ItemCategory(
    name: 'Anahtar',
    icon: 'key',
    order: 3,
    isActive: true,
  ),
  'canta': ItemCategory(name: 'Çanta', icon: 'bag', order: 4, isActive: true),
  'evrak': ItemCategory(
    name: 'Kimlik ve evrak',
    icon: 'document',
    order: 5,
    isActive: true,
  ),
  'elektronik': ItemCategory(
    name: 'Elektronik',
    icon: 'devices',
    order: 6,
    isActive: true,
  ),
  'giyim': ItemCategory(
    name: 'Giyim ve aksesuar',
    icon: 'clothes',
    order: 7,
    isActive: true,
  ),
  'evcil': ItemCategory(
    name: 'Evcil hayvan',
    icon: 'pets',
    order: 8,
    isActive: true,
  ),
  'diger': ItemCategory(name: 'Diğer', icon: 'other', order: 9, isActive: true),
};

const seedDistricts = <String, District>{
  'battalgazi': District(name: 'Battalgazi', isActive: true),
  'yesilyurt': District(name: 'Yeşilyurt', isActive: true),
  'akcadag': District(name: 'Akçadağ', isActive: true),
  'arapgir': District(name: 'Arapgir', isActive: true),
  'arguvan': District(name: 'Arguvan', isActive: true),
  'darende': District(name: 'Darende', isActive: true),
  'dogansehir': District(name: 'Doğanşehir', isActive: true),
  'doganyol': District(name: 'Doğanyol', isActive: true),
  'hekimhan': District(name: 'Hekimhan', isActive: true),
  'kale': District(name: 'Kale', isActive: true),
  'kuluncak': District(name: 'Kuluncak', isActive: true),
  'puturge': District(name: 'Pütürge', isActive: true),
  'yazihan': District(name: 'Yazıhan', isActive: true),
};

/// Adres ve telefonlar kurumların kendi sitelerinden (2026-12-25). Kurumların
/// bulunan eşya kabul ettiği **teyit edilmedi**; bu yüzden pasif yüklenir.
const seedDropOffPoints = <String, DropOffPoint>{
  'battalgazi-belediyesi': DropOffPoint(
    name: 'Battalgazi Belediyesi',
    type: DropOffType.municipality,
    districtId: 'battalgazi',
    address: 'Üçbağlar Mah. Sivas Cad. No:48, Battalgazi',
    phone: '0422 322 00 50',
    isActive: false,
  ),
  'yesilyurt-belediyesi': DropOffPoint(
    name: 'Yeşilyurt Belediyesi',
    type: DropOffType.municipality,
    districtId: 'yesilyurt',
    address: 'Turgut Özal Mah. Gülümser Cad. No:2, Yeşilyurt',
    phone: '0422 377 77 77',
    isActive: false,
  ),
  'buyuksehir-belediyesi': DropOffPoint(
    name: 'Malatya Büyükşehir Belediyesi',
    type: DropOffType.municipality,
    districtId: 'yesilyurt',
    address: 'İnönü Mah. İnönü Cad. No:182, Yeşilyurt',
    phone: '444 51 44',
    isActive: false,
  ),
  'motas': DropOffPoint(
    name: 'MOTAŞ (toplu taşıma)',
    type: DropOffType.transport,
    districtId: 'yesilyurt',
    address: 'Hoca Ahmet Yesevi Mah. Şehir Mezarlığı Cad. No:4/3, Yeşilyurt',
    workingHours: 'Pazartesi–Cuma 07:45–17:45',
    phone: '0422 502 25 02',
    isActive: false,
  ),
};

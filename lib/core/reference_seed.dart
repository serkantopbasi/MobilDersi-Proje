import '../models/reference_models.dart';

/// Varsayılan referans veri. Kimlikler sabit ve ASCII'dir (idempotent yükleme).
/// İlçe listesi resmî kaynaktan doğrulanmalıdır (docs/prompts/reference-data.md §4.3).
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

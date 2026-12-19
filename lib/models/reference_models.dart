// Referans (tanım) veri modelleri. Şema: docs/04-database-design.md §3.3–3.6.
// `fromMap` eksik/yanlış tipli alanda çökmez, güvenli varsayılan verir.

String _str(Object? v) => v is String ? v : '';

class ItemCategory {
  const ItemCategory({
    this.id = '',
    required this.name,
    required this.icon,
    required this.order,
    required this.isActive,
  });

  final String id;
  final String name;

  /// İkon anahtarı (`core/category_icons.dart`).
  final String icon;
  final int order;
  final bool isActive;

  factory ItemCategory.fromMap(String id, Map<String, dynamic> m) => ItemCategory(
        id: id,
        name: _str(m['name']),
        icon: _str(m['icon']),
        order: m['order'] is int ? m['order'] as int : 999,
        isActive: m['isActive'] == true,
      );

  Map<String, dynamic> toMap() =>
      {'name': name, 'icon': icon, 'order': order, 'isActive': isActive};

  ItemCategory copyWith({String? name, String? icon, int? order, bool? isActive}) =>
      ItemCategory(
        id: id,
        name: name ?? this.name,
        icon: icon ?? this.icon,
        order: order ?? this.order,
        isActive: isActive ?? this.isActive,
      );
}

class District {
  const District({this.id = '', required this.name, required this.isActive});

  final String id;
  final String name;
  final bool isActive;

  factory District.fromMap(String id, Map<String, dynamic> m) => District(
        id: id,
        name: _str(m['name']),
        isActive: m['isActive'] == true,
      );

  Map<String, dynamic> toMap() => {'name': name, 'isActive': isActive};

  District copyWith({String? name, bool? isActive}) => District(
        id: id,
        name: name ?? this.name,
        isActive: isActive ?? this.isActive,
      );
}

class Neighborhood {
  const Neighborhood({
    this.id = '',
    required this.name,
    required this.districtId,
    required this.isActive,
  });

  final String id;
  final String name;
  final String districtId;
  final bool isActive;

  factory Neighborhood.fromMap(String id, Map<String, dynamic> m) =>
      Neighborhood(
        id: id,
        name: _str(m['name']),
        districtId: _str(m['districtId']),
        isActive: m['isActive'] == true,
      );

  Map<String, dynamic> toMap() =>
      {'name': name, 'districtId': districtId, 'isActive': isActive};

  Neighborhood copyWith({String? name, String? districtId, bool? isActive}) =>
      Neighborhood(
        id: id,
        name: name ?? this.name,
        districtId: districtId ?? this.districtId,
        isActive: isActive ?? this.isActive,
      );
}

enum DropOffType {
  municipality,
  police,
  transport,
  other;

  static DropOffType fromString(String? v) => DropOffType.values
      .firstWhere((t) => t.name == v, orElse: () => DropOffType.other);

  String get label => switch (this) {
        DropOffType.municipality => 'Belediye',
        DropOffType.police => 'Emniyet/Jandarma',
        DropOffType.transport => 'Toplu taşıma',
        DropOffType.other => 'Diğer',
      };
}

class DropOffPoint {
  const DropOffPoint({
    this.id = '',
    required this.name,
    required this.type,
    required this.districtId,
    required this.address,
    this.workingHours,
    this.phone,
    required this.isActive,
  });

  final String id;
  final String name;
  final DropOffType type;
  final String districtId;
  final String address;
  final String? workingHours;
  final String? phone;
  final bool isActive;

  factory DropOffPoint.fromMap(String id, Map<String, dynamic> m) =>
      DropOffPoint(
        id: id,
        name: _str(m['name']),
        type: DropOffType.fromString(m['type'] as String?),
        districtId: _str(m['districtId']),
        address: _str(m['address']),
        workingHours: m['workingHours'] is String &&
                (m['workingHours'] as String).isNotEmpty
            ? m['workingHours'] as String
            : null,
        phone: m['phone'] is String && (m['phone'] as String).isNotEmpty
            ? m['phone'] as String
            : null,
        isActive: m['isActive'] == true,
      );

  /// Boş isteğe bağlı alanlar yazılmaz (kurallar hasOnly ile uyumlu).
  Map<String, dynamic> toMap() => {
        'name': name,
        'type': type.name,
        'districtId': districtId,
        'address': address,
        if (workingHours != null && workingHours!.isNotEmpty)
          'workingHours': workingHours,
        if (phone != null && phone!.isNotEmpty) 'phone': phone,
        'isActive': isActive,
      };

  DropOffPoint copyWith({bool? isActive}) => DropOffPoint(
        id: id,
        name: name,
        type: type,
        districtId: districtId,
        address: address,
        workingHours: workingHours,
        phone: phone,
        isActive: isActive ?? this.isActive,
      );
}

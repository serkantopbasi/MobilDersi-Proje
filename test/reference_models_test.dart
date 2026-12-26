import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/core/category_icons.dart';
import 'package:mobil_ders_projesi/core/data_errors.dart';
import 'package:mobil_ders_projesi/core/reference_seed.dart';
import 'package:mobil_ders_projesi/core/reference_validators.dart';
import 'package:mobil_ders_projesi/core/turkish.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:mobil_ders_projesi/models/reference_models.dart';

void main() {
  group('Modeller', () {
    test('M-1 gidiş-dönüş', () {
      const c = ItemCategory(name: 'Cüzdan', icon: 'wallet', order: 1, isActive: true);
      expect(ItemCategory.fromMap('a', c.toMap()).toMap(), c.toMap());
      const d = District(name: 'Kale', isActive: false);
      expect(District.fromMap('a', d.toMap()).isActive, isFalse);
      const n = Neighborhood(name: 'X', districtId: 'kale', isActive: true);
      expect(Neighborhood.fromMap('a', n.toMap()).districtId, 'kale');
      const p = DropOffPoint(
          name: 'Nokta',
          type: DropOffType.police,
          districtId: 'kale',
          address: 'Adres 1',
          workingHours: '09-17',
          phone: '0422 000 00 00',
          isActive: true);
      final back = DropOffPoint.fromMap('a', p.toMap());
      expect(back.type, DropOffType.police);
      expect(back.phone, '0422 000 00 00');
    });

    test('M-2 eksik/yanlış tipli alan çökmez', () {
      final c = ItemCategory.fromMap('a', {'name': 5, 'order': 'x'});
      expect(c.name, '');
      expect(c.order, 999);
      expect(c.isActive, isFalse);
      expect(DropOffPoint.fromMap('a', {}).type, DropOffType.other);
    });

    test('M-3 bilinmeyen tür other; boş isteğe bağlı alan yazılmaz', () {
      expect(DropOffType.fromString('zzz'), DropOffType.other);
      const p = DropOffPoint(
          name: 'N', type: DropOffType.other, districtId: 'd', address: 'abcde', isActive: true);
      expect(p.toMap().containsKey('phone'), isFalse);
      expect(p.toMap().containsKey('workingHours'), isFalse);
    });
  });

  group('Doğrulayıcılar', () {
    test('V-1 ad sınırları', () {
      expect(validateRefName(''), isNotNull);
      expect(validateRefName('a'), isNotNull);
      expect(validateRefName('ab'), isNull);
      expect(validateRefName('a' * 40), isNull);
      expect(validateRefName('a' * 41), isNotNull);
      expect(validateRefName('  ab  '), isNull); // kırpılır
    });
    test('V-2 adres', () {
      expect(validateAddress('abcd'), isNotNull);
      expect(validateAddress('abcde'), isNull);
      expect(validateAddress('a' * 201), isNotNull);
    });
    test('V-3 telefon', () {
      expect(validatePhone(''), isNull);
      expect(validatePhone(null), isNull);
      expect(validatePhone('abc12345'), isNotNull);
      expect(validatePhone('123456'), isNotNull);
      expect(validatePhone('1234567'), isNull);
      expect(validatePhone('+90 (422) 123-45-67'), isNull);
      expect(validatePhone('1' * 21), isNotNull);
    });
    test('V-4 çalışma saati', () {
      expect(validateWorkingHours(''), isNull);
      expect(validateWorkingHours('a' * 100), isNull);
      expect(validateWorkingHours('a' * 101), isNotNull);
    });
  });

  group('Yardımcılar', () {
    test('E-1 permission-denied', () {
      expect(dataErrorMessage(FirebaseException(plugin: 'x', code: 'permission-denied')),
          'Bu işlem için yetkiniz yok.');
    });
    test('E-2 unavailable', () {
      expect(dataErrorMessage(FirebaseException(plugin: 'x', code: 'unavailable')),
          contains('İnternet'));
    });
    test('E-3 bilinmeyen: ayrıntı sızmaz', () {
      expect(dataErrorMessage(Exception('gizli detay')), isNot(contains('gizli')));
    });
    test('I-1 ikon anahtarları', () {
      expect(categoryIcon('wallet'), Icons.account_balance_wallet_outlined);
      expect(categoryIcon('???'), Icons.category_outlined);
      expect(categoryIconKeys.length, 9);
    });
    test('T-1 Türkçe sıralama ve küçültme', () {
      final l = ['Şiran', 'Çam', 'Zeytin', 'Ağaç', 'İnci', 'Isparta', 'Ürün', 'Ova']
        ..sort(compareTr);
      expect(l, ['Ağaç', 'Çam', 'Isparta', 'İnci', 'Ova', 'Şiran', 'Ürün', 'Zeytin']);
      expect(trLower('IŞIK İLÇE'), 'ışık ilçe');
      expect(nameKey('  Kale   '), nameKey('KALE'));
    });
    test('S-1 tohum: 9 kategori, 13 ilçe, ASCII ve tekil kimlik', () {
      expect(seedCategories.length, 9);
      expect(seedDistricts.length, 13);
      final all = seedNeighborhoods();
      expect(all.length, 719);
      expect(all.values.map((n) => n.districtId).toSet(), {
        ...seedDistricts.keys,
      });
      for (final n in all.values) {
        expect(n.name.length, inInclusiveRange(2, 60));
      }
      // Elle eklenmiş aynı ad (büyük/küçük harf farkıyla) yinelenmez.
      final manual = Neighborhood(
        name: 'BAĞLICA',
        districtId: 'kale',
        isActive: true,
      );
      expect(seedNeighborhoods([manual]).length, 718);
      // Teyit edilmemiş teslim noktaları pasif ve var olan ilçeye bağlı.
      for (final p in seedDropOffPoints.values) {
        expect(p.isActive, isFalse);
        expect(seedDistricts, contains(p.districtId));
        expect(p.address.length, inInclusiveRange(5, 200));
        expect(p.phone!.length, lessThanOrEqualTo(20));
      }
      for (final id in [...seedCategories.keys, ...seedDistricts.keys]) {
        expect(RegExp(r'^[a-z]+$').hasMatch(id), isTrue, reason: id);
      }
      expect(seedCategories.values.map((c) => c.order).toSet().length, 9);
    });
  });
}

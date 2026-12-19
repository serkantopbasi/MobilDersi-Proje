import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/core/item_validators.dart';
import 'package:mobil_ders_projesi/core/keywords.dart';
import 'package:mobil_ders_projesi/core/sensitive_data.dart';
import 'package:mobil_ders_projesi/models/item.dart';

void main() {
  group('Item modeli', () {
    final full = {
      'type': 'found',
      'status': 'under_review',
      'title': 'Anahtar',
      'description': 'Kırmızı kılıflı anahtar',
      'categoryId': 'anahtar',
      'categoryName': 'Anahtar',
      'districtId': 'kale',
      'districtName': 'Kale',
      'neighborhoodId': 'n1',
      'eventDate': Timestamp.fromDate(DateTime(2026, 12, 1)),
      'currentLocationNote': 'Bende',
      'keywords': ['anahtar', 5, 'kırmızı'],
      'photoCount': 2,
      'reportCount': 1,
      'expiresAt': Timestamp.fromDate(DateTime(2027, 2, 1)),
      'createdBy': 'u1',
    };

    test('I-M1 alanları okur; liste içindeki yanlış tip atılır', () {
      final i = Item.fromMap('a', full);
      expect(i.type, ItemType.found);
      expect(i.status, ItemStatus.underReview);
      expect(i.keywords, ['anahtar', 'kırmızı']);
      expect(i.neighborhoodId, 'n1');
      expect(i.photoCount, 2);
      expect(i.eventDate, DateTime(2026, 12, 1));
    });

    test('I-M2 bilinmeyen durum removed (gizli, güvenli)', () {
      expect(ItemStatus.fromString('???'), ItemStatus.removed);
      expect(ItemStatus.fromString(null), ItemStatus.removed);
    });

    test('I-M3 bozuk/boş veri çökmez', () {
      final i = Item.fromMap('a', {'title': 5, 'keywords': 'x', 'eventDate': 'x'});
      expect(i.title, '');
      expect(i.keywords, isEmpty);
      expect(i.eventDate, DateTime.fromMillisecondsSinceEpoch(0));
      expect(i.neighborhoodId, isNull);
    });

    test('I-M4 isExpired ve isOwnedBy', () {
      final i = Item.fromMap('a', full);
      expect(i.isExpired(DateTime(2027, 3, 1)), isTrue);
      expect(i.isExpired(DateTime(2027, 1, 1)), isFalse);
      expect(i.isOwnedBy('u1'), isTrue);
      expect(i.isOwnedBy('u2'), isFalse);
    });

    test('I-M5 durum değerleri ve etiketleri', () {
      expect(ItemStatus.underReview.value, 'under_review');
      expect(ItemStatus.pending.label, 'Onay bekliyor');
      expect(ItemType.lost.label, 'Kayıp');
      expect(ItemType.found.label, 'Bulunan');
    });
  });

  group('buildKeywords', () {
    test('K-1 Türkçe küçültme, kısa kelimeler atılır, tekil', () {
      // "ve" (2 harf) atılır, "ile" (3 harf) kalır.
      expect(buildKeywords('IŞIK Çanta', 'ışık ile çanta ve DEFTER'),
          ['ışık', 'çanta', 'ile', 'defter']);
    });
    test('K-2 başlık önce, noktalama ayırıcı', () {
      expect(buildKeywords('Telefon', 'siyah, kılıflı; telefon!'),
          ['telefon', 'siyah', 'kılıflı']);
    });
    test('K-3 en çok 30', () {
      final big = List.generate(50, (i) => 'kelime$i').join(' ');
      expect(buildKeywords('x', big).length, 30);
    });
    test('K-4 boş girdi', () {
      expect(buildKeywords('', ''), isEmpty);
    });
  });

  group('containsSensitiveData', () {
    test('S-1 T.C. kimlik (11 hane), gruplu da', () {
      expect(containsSensitiveData('no 12345678901'), isTrue);
      expect(containsSensitiveData('123 456 789 01'), isTrue);
    });
    test('S-2 kart numarası (16 hane gruplu)', () {
      expect(containsSensitiveData('4111 1111 1111 1111'), isTrue);
      expect(containsSensitiveData('4111-1111-1111-1111'), isTrue);
    });
    test('S-3 IBAN', () {
      expect(containsSensitiveData('TR33 0006 1005 1978 6457 8413 26'), isTrue);
      expect(containsSensitiveData('tr330006100519786457841326'), isTrue);
    });
    test('S-4 telefon: 05xx, 5xx, +90', () {
      expect(containsSensitiveData('0532 123 45 67'), isTrue);
      expect(containsSensitiveData('(0532) 123 45 67'), isTrue);
      expect(containsSensitiveData('532 123 45 67'), isTrue);
      expect(containsSensitiveData('+90 532 123 45 67'), isTrue);
    });
    test('S-5 masum sayılar geçer', () {
      for (final t in [
        '12.12.2026 tarihinde',
        '3 adet kart ve 2 anahtar',
        'seri no 123456789',
        'saat 14:30 civarı',
        'Plaka 44 ABC 123',
        '1234567890', // 10 hane ama 5 ile başlamıyor
      ]) {
        expect(containsSensitiveData(t), isFalse, reason: t);
      }
    });
  });

  group('Doğrulayıcılar', () {
    test('V-1 başlık 2/3/80/81', () {
      expect(validateItemTitle('ab'), isNotNull);
      expect(validateItemTitle('abc'), isNull);
      expect(validateItemTitle('a' * 80), isNull);
      expect(validateItemTitle('a' * 81), isNotNull);
      expect(validateItemTitle('  '), 'Başlık gerekli.');
    });
    test('V-2 açıklama 9/10/1000/1001 ve hassas veri', () {
      expect(validateItemDescription('a' * 9), isNotNull);
      expect(validateItemDescription('a' * 10), isNull);
      expect(validateItemDescription('a' * 1000), isNull);
      expect(validateItemDescription('a' * 1001), isNotNull);
      expect(validateItemDescription('beni 05321234567 numaradan arayın'),
          sensitiveDataMessage);
    });
    test('V-3 konum notu', () {
      expect(validateLocationNote(''), isNull);
      expect(validateLocationNote('a' * 201), isNotNull);
      expect(validateLocationNote('05321234567'), sensitiveDataMessage);
    });
    test('V-4 olay tarihi: gelecek, sınır, 366 gün', () {
      final now = DateTime(2026, 12, 17, 15);
      expect(validateEventDate(null, now), 'Tarih seçin.');
      expect(validateEventDate(DateTime(2026, 12, 17), now), isNull);
      expect(validateEventDate(DateTime(2026, 12, 18), now), 'Tarih gelecekte olamaz.');
      expect(validateEventDate(DateTime(2025, 12, 17), now), isNull); // tam 365 gün
      expect(validateEventDate(DateTime(2025, 12, 16), now), isNotNull); // 366 gün
    });
    test('V-5 ret gerekçesi 2/3/300/301', () {
      expect(validateRejectionReason('ab'), isNotNull);
      expect(validateRejectionReason('abc'), isNull);
      expect(validateRejectionReason('a' * 300), isNull);
      expect(validateRejectionReason('a' * 301), isNotNull);
      expect(validateRejectionReason(''), 'Gerekçe gerekli.');
    });
  });
}

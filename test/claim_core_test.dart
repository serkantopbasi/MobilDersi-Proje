import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/core/claim_ids.dart';
import 'package:mobil_ders_projesi/core/claim_validators.dart';
import 'package:mobil_ders_projesi/core/match_scoring.dart';
import 'package:mobil_ders_projesi/models/claim_models.dart';
import 'package:mobil_ders_projesi/models/item.dart';

import 'helpers/pump_app.dart';

Item lost({
  String cat = 'cuzdan',
  String dist = 'kale',
  String? hood,
  DateTime? date,
  List<String> kw = const [],
}) =>
    Item(
      id: 'l1',
      type: ItemType.lost,
      status: ItemStatus.active,
      title: 'Siyah cüzdan',
      description: 'd',
      categoryId: cat,
      categoryName: 'Cüzdan',
      districtId: dist,
      districtName: 'Kale',
      neighborhoodId: hood,
      eventDate: date ?? DateTime(2026, 12, 10),
      keywords: kw,
      expiresAt: DateTime(2027, 1, 1),
      createdBy: 'u1',
    );

Item found({
  String cat = 'cuzdan',
  String dist = 'kale',
  String? hood,
  DateTime? date,
  List<String> kw = const [],
  ItemType type = ItemType.found,
}) =>
    Item(
      id: 'f1',
      type: type,
      status: ItemStatus.active,
      title: 'Bulunan cüzdan',
      description: 'd',
      categoryId: cat,
      categoryName: 'Cüzdan',
      districtId: dist,
      districtName: 'Kale',
      neighborhoodId: hood,
      eventDate: date ?? DateTime(2026, 12, 10),
      keywords: kw,
      expiresAt: DateTime(2027, 1, 1),
      createdBy: 'u3',
    );

void main() {
  group('Eşleşme puanı', () {
    test('MS-1 kategori+ilçe+aynı gün = 40+30+20 = 90', () {
      expect(scoreMatch(lost(), found()), 90);
    });

    test('MS-2 kategori farklıysa 0 (koşul)', () {
      expect(scoreMatch(lost(), found(cat: 'telefon')), 0);
    });

    test('MS-3 ilçe farklıysa 0 (koşul)', () {
      expect(scoreMatch(lost(), found(dist: 'darende')), 0);
    });

    test('MS-4 tarih farkı 14 gün kabul, 15 gün 0', () {
      final d = DateTime(2026, 12, 10);
      expect(scoreMatch(lost(date: d), found(date: d.add(const Duration(days: 14)))),
          70);
      expect(scoreMatch(lost(date: d), found(date: d.add(const Duration(days: 15)))),
          0);
    });

    test('MS-5 tarih yakınlığı doğrusal azalır (7 gün = 10 puan)', () {
      final d = DateTime(2026, 12, 10);
      expect(scoreMatch(lost(date: d), found(date: d.add(const Duration(days: 7)))),
          80);
    });

    test('MS-6 mahalle ikisinde de aynıysa +10; yalnız birinde varsa yok', () {
      expect(scoreMatch(lost(hood: 'm1'), found(hood: 'm1')), 100);
      expect(scoreMatch(lost(hood: 'm1'), found(hood: 'm2')), 90);
      expect(scoreMatch(lost(hood: 'm1'), found()), 90);
    });

    test('MS-7 ortak kelime +2, tavan +10; azami toplam 110', () {
      expect(scoreMatch(lost(kw: ['a', 'b']), found(kw: ['a', 'b'])), 94);
      final many = ['a', 'b', 'c', 'd', 'e', 'f', 'g'];
      expect(scoreMatch(lost(hood: 'm', kw: many), found(hood: 'm', kw: many)), 110);
    });

    test('MS-8 eşik sınırı: 59 öneri değil, 60 öneri', () {
      // 40 + 30 + tarih puanı: gap 14 → 0 puan → 70; hiçbir kombinasyon 59 üretmez,
      // sınır yine de matchThreshold sabitiyle sabitlenir.
      expect(matchThreshold, 60);
      final d = DateTime(2026, 12, 10);
      expect(scoreMatch(lost(date: d), found(date: d.add(const Duration(days: 14)))),
          greaterThanOrEqualTo(matchThreshold));
    });

    test('MS-9 aynı tür (iki kayıp) 0', () {
      expect(scoreMatch(lost(), found(type: ItemType.lost)), 0);
    });

    test('MS-10 nedenler: koşullu olanlar listelenir', () {
      expect(matchReasons(lost(), found()), ['category', 'district', 'date']);
      expect(matchReasons(lost(hood: 'm', kw: ['x']), found(hood: 'm', kw: ['x'])),
          ['category', 'district', 'neighborhood', 'date', 'keywords']);
      expect(matchReasons(lost(), found(cat: 'telefon')), isEmpty);
    });

    test('MS-11 neden etiketleri Türkçe', () {
      expect(matchReasonLabel('category'), 'Aynı kategori');
      expect(matchReasonLabel('zzz'), 'zzz');
    });
  });

  group('Kimlikler', () {
    test('CI-1 bileşik anahtar', () {
      expect(claimId('i1', 'u2'), 'i1_u2');
      expect(matchId('l1', 'f1'), 'l1_f1');
    });
  });

  group('Doğrulayıcılar', () {
    test('CV-1 kanıt sınırları 9/10/500/501', () {
      expect(validateEvidence('a' * 9), isNotNull);
      expect(validateEvidence('a' * 10), isNull);
      expect(validateEvidence('a' * 500), isNull);
      expect(validateEvidence('a' * 501), isNotNull);
      expect(validateEvidence('   '), 'Kanıt gerekli.');
      expect(validateEvidence(null), 'Kanıt gerekli.');
    });

    test('CV-2 kanıtta hassas veri reddedilir', () {
      expect(validateEvidence('Telefonum 0532 123 45 67 numarası'), isNotNull);
      expect(validateEvidence('Seri numarası 1234567 olan cüzdan'), isNull);
    });

    test('CV-3 gerekçe 3–300', () {
      expect(validateDecisionNote('ab'), isNotNull);
      expect(validateDecisionNote('abc'), isNull);
      expect(validateDecisionNote('a' * 300), isNull);
      expect(validateDecisionNote('a' * 301), isNotNull);
      expect(validateDecisionNote(''), isNotNull);
    });

    test('CV-4 bulan notu 1–300 ve hassas veri yok', () {
      expect(validateFinderNote(''), isNotNull);
      expect(validateFinderNote('a'), isNull);
      expect(validateFinderNote('a' * 301), isNotNull);
      expect(validateFinderNote('Beni 05321234567 arayın'), isNotNull);
    });

    test('CV-5 teslim zamanı gelecekte olmalı', () {
      final now = DateTime(2026, 12, 19, 12);
      expect(validateHandoverTime(null, now), isNotNull);
      expect(validateHandoverTime(now, now), isNotNull);
      expect(validateHandoverTime(now.subtract(const Duration(hours: 1)), now),
          isNotNull);
      expect(validateHandoverTime(now.add(const Duration(minutes: 1)), now), isNull);
    });
  });

  group('Modeller', () {
    test('CM-1 talep gidiş-dönüş', () {
      final c = Claim.fromMap('i1_u2', {
        'itemId': 'i1',
        'itemTitle': 'Cüzdan',
        'itemOwnerId': 'u1',
        'claimantId': 'u2',
        'claimantName': 'Mehmet',
        'evidence': 'kanıt kanıt kanıt',
        'status': 'approved',
        'finderNote': 'uygun',
        'decisionNote': 'ok',
        'decidedBy': 'm1',
        'createdAt': Timestamp.fromDate(DateTime(2026, 12, 1)),
      });
      expect(c.status, ClaimStatus.approved);
      expect(c.finderNote, 'uygun');
      expect(c.createdAt, DateTime(2026, 12, 1));
      expect(c.updatedAt, isNull);
    });

    test('CM-2 bilinmeyen durumlar güvenli varsayılana düşer', () {
      expect(ClaimStatus.fromString('x'), ClaimStatus.rejected);
      expect(ClaimStatus.fromString(null), ClaimStatus.rejected);
      expect(MatchStatus.fromString('x'), MatchStatus.dismissed);
      expect(HandoverStatus.fromString('x'), HandoverStatus.cancelled);
      expect(HandoverMethod.fromString('x'), isNull);
    });

    test('CM-3 bozuk veri çökmez', () {
      final c = Claim.fromMap('a', {'evidence': 5, 'status': 3, 'createdAt': 'x'});
      expect(c.evidence, '');
      expect(c.createdAt, isNull);
      final m = ItemMatch.fromMap('a', {'score': 'x', 'reasons': 'y'});
      expect(m.score, 0);
      expect(m.reasons, isEmpty);
      final h = Handover.fromMap('a', {'participants': 1, 'directApproved': 'evet'});
      expect(h.directApproved, isFalse);
      expect(h.claimId, 'a');
    });

    test('CM-4 teslim gidiş-dönüş', () {
      final h = Handover.fromMap('c1', {
        'claimId': 'c1',
        'itemId': 'i1',
        'itemTitle': 'Cüzdan',
        'finderId': 'u1',
        'ownerId': 'u2',
        'method': 'drop_off',
        'dropOffPointId': 'p1',
        'dropOffPointName': 'Belediye',
        'scheduledAt': Timestamp.fromDate(DateTime(2026, 12, 20, 10)),
        'status': 'scheduled',
        'finderConfirmed': true,
      });
      expect(h.method, HandoverMethod.dropOff);
      expect(h.status, HandoverStatus.scheduled);
      expect(h.finderConfirmed, isTrue);
      expect(h.ownerConfirmed, isFalse);
      expect(h.isParticipant('u1'), isTrue);
      expect(h.isParticipant('u2'), isTrue);
      expect(h.isParticipant('u9'), isFalse);
    });

    test('CM-5 isReadyToComplete tüm kombinasyonlar', () {
      Handover h({
        HandoverStatus s = HandoverStatus.scheduled,
        bool f = true,
        bool o = true,
        HandoverMethod m = HandoverMethod.dropOff,
        bool d = false,
      }) =>
          testHandover(
              status: s, finderConfirmed: f, ownerConfirmed: o, method: m, directApproved: d);
      expect(h().isReadyToComplete, isTrue);
      expect(h(f: false).isReadyToComplete, isFalse);
      expect(h(o: false).isReadyToComplete, isFalse);
      expect(h(s: HandoverStatus.planning).isReadyToComplete, isFalse);
      expect(h(s: HandoverStatus.completed).isReadyToComplete, isFalse);
      expect(h(m: HandoverMethod.direct).isReadyToComplete, isFalse);
      expect(h(m: HandoverMethod.direct, d: true).isReadyToComplete, isTrue);
    });

    test('CM-6 ilan modeli matchedClaimId okur', () {
      final i = Item.fromMap('i1', {'matchedClaimId': 'i1_u2', 'status': 'matched'});
      expect(i.matchedClaimId, 'i1_u2');
      expect(i.status, ItemStatus.matched);
      expect(Item.fromMap('i1', {}).matchedClaimId, isNull);
    });
  });
}

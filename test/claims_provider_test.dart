import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/claim_models.dart';
import 'package:mobil_ders_projesi/models/item.dart';
import 'package:mobil_ders_projesi/models/reference_models.dart';
import 'package:mobil_ders_projesi/providers/claims_provider.dart';

import 'helpers/fake_claim_repositories.dart';
import 'helpers/pump_app.dart';

final now = DateTime(2026, 12, 19, 12);

class Rig {
  Rig({
    FakeClaimRepository? claims,
    FakeMatchRepository? matches,
    FakeHandoverRepository? handovers,
  })  : c = claims ?? FakeClaimRepository(),
        m = matches ?? FakeMatchRepository(),
        h = handovers ?? FakeHandoverRepository() {
    p = ClaimsProvider(c, m, h, now: () => now);
  }

  final FakeClaimRepository c;
  final FakeMatchRepository m;
  final FakeHandoverRepository h;
  late final ClaimsProvider p;

  Future<Rig> start({String uid = 'u2', bool staff = false}) async {
    p.start(uid, isStaff: staff);
    await Future<void>.delayed(Duration.zero);
    return this;
  }
}

Item foundItem({
  String id = 'i1',
  String owner = 'u1',
  ItemStatus status = ItemStatus.active,
  ItemType type = ItemType.found,
  DateTime? expires,
}) =>
    testItem(
        id: id,
        type: type,
        status: status,
        createdBy: owner,
        expiresAt: expires ?? DateTime(2027, 1, 1));

DropOffPoint point({bool active = true}) => DropOffPoint(
    id: 'p1',
    name: 'Belediye',
    type: DropOffType.municipality,
    districtId: 'kale',
    address: 'Merkez mah. 1',
    isActive: active);

void main() {
  group('Akışlar', () {
    test('CP-1 yükleniyor → veri gelince bitiyor, listeler dolu', () async {
      final gate = Completer<void>();
      final r = Rig(claims: FakeClaimRepository(mine: [testClaim()])..streamGate = gate);
      r.p.start('u2', isStaff: false);
      expect(r.p.loading, isTrue);
      gate.complete();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(r.p.loading, isFalse);
      expect(r.p.myClaims, hasLength(1));
    });

    test('CP-2 staff dışında kuyruklar boş kalır, staff için dolar ve sıralanır', () async {
      final claims = FakeClaimRepository(pending: [
        testClaim(id: 'b', createdAt: DateTime(2026, 12, 15)),
        testClaim(id: 'a', createdAt: DateTime(2026, 12, 1)),
      ]);
      final matches = FakeMatchRepository(suggested: [
        testMatch(id: 'm1', score: 70),
        testMatch(id: 'm2', score: 95),
      ]);
      final user = await Rig(claims: claims, matches: matches).start();
      expect(user.p.pendingClaims, isEmpty);
      expect(user.p.suggestedMatches, isEmpty);
      final staff = await Rig(claims: claims, matches: matches).start(staff: true);
      expect(staff.p.pendingClaims.map((c) => c.id), ['a', 'b']); // en eski önce
      expect(staff.p.suggestedMatches.map((m) => m.id), ['m2', 'm1']); // puan azalan
    });

    test('CP-3 akış hatası Türkçe mesaj verir; restart tekrar dener', () async {
      final r = Rig(claims: FakeClaimRepository()..streamError = true);
      await r.start();
      expect(r.p.error, isNotNull);
      r.c.streamError = false;
      r.p.restart();
      await Future<void>.delayed(Duration.zero);
      expect(r.p.error, isNull);
    });

    test('CP-4 stop her şeyi temizler', () async {
      final r = await Rig(claims: FakeClaimRepository(mine: [testClaim()]))
          .start(staff: true);
      r.p.stop();
      expect(r.p.myClaims, isEmpty);
      expect(r.p.loading, isFalse);
    });

    test('CP-5 sorgu yardımcıları', () async {
      final r = await Rig(
        claims: FakeClaimRepository(mine: [testClaim()], incoming: [
          testClaim(id: 'x', status: ClaimStatus.pending),
          testClaim(id: 'y', status: ClaimStatus.approved),
        ]),
        handovers: FakeHandoverRepository(mine: [testHandover()]),
        matches: FakeMatchRepository(forOwner: [
          testMatch(id: 'a'),
          testMatch(id: 'b', status: MatchStatus.dismissed),
        ]),
      ).start();
      expect(r.p.myClaimFor('i1')?.id, 'i1_u2');
      expect(r.p.myClaimFor('yok'), isNull);
      expect(r.p.pendingIncomingCount, 1);
      expect(r.p.handoverById('i1_u2'), isNotNull);
      expect(r.p.handoverForClaim('i1_u2'), isNotNull);
      expect(r.p.visibleMyMatches.map((m) => m.id), ['a']);
    });
  });

  group('Talep açma', () {
    test('CP-6 başarılı talep: kanıt normalize, doğru çağrı', () async {
      final r = await Rig().start();
      final ok = await r.p.createClaim(foundItem(), '  mavi   anahtarlık var  ',
          claimantName: ' Mehmet  Kaya ');
      expect(ok, isTrue);
      final (d, itemId, uid, name) = r.c.created.single;
      expect(d.evidence, 'mavi anahtarlık var');
      expect(itemId, 'i1');
      expect(uid, 'u2');
      expect(name, 'Mehmet Kaya');
    });

    test('CP-7 kendi ilanına talep reddedilir', () async {
      final r = await Rig().start(uid: 'u1');
      expect(await r.p.createClaim(foundItem(owner: 'u1'), 'mavi anahtarlık var',
          claimantName: 'A'), isFalse);
      expect(r.p.error, 'Kendi ilanınıza talepte bulunamazsınız.');
      expect(r.c.created, isEmpty);
    });

    test('CP-8 found olmayan / active olmayan / süresi dolmuş ilan reddedilir', () async {
      final r = await Rig().start();
      for (final i in [
        foundItem(type: ItemType.lost),
        foundItem(status: ItemStatus.pending),
        foundItem(status: ItemStatus.matched),
        foundItem(expires: DateTime(2026, 12, 1)),
      ]) {
        expect(await r.p.createClaim(i, 'mavi anahtarlık var', claimantName: 'A'), isFalse);
        expect(r.p.error, 'Bu ilan artık talep almıyor.');
      }
      expect(r.c.created, isEmpty);
    });

    test('CP-9 aynı ilana ikinci talep (her durumda) reddedilir', () async {
      final r = await Rig(
              claims: FakeClaimRepository(
                  mine: [testClaim(status: ClaimStatus.withdrawn)]))
          .start();
      expect(await r.p.createClaim(foundItem(), 'mavi anahtarlık var', claimantName: 'A'),
          isFalse);
      expect(r.p.error, 'Bu ilana zaten talepte bulundunuz.');
    });

    test('CP-10 kısa kanıt ve hassas veri reddedilir', () async {
      final r = await Rig().start();
      expect(await r.p.createClaim(foundItem(), 'kısa', claimantName: 'A'), isFalse);
      expect(await r.p.createClaim(foundItem(), 'Beni 0532 123 45 67 arayın', claimantName: 'A'),
          isFalse);
      expect(r.c.created, isEmpty);
    });

    test('CP-11 oturum yoksa (viewer akışı açılmaz) yetki hatası', () async {
      final r = Rig();
      expect(await r.p.createClaim(foundItem(), 'mavi anahtarlık var', claimantName: 'A'),
          isFalse);
      expect(r.p.error, 'Bu işlem için yetkiniz yok.');
    });

    test('CP-12 permission-denied: ikinci talep/artık yayında değil mesajı', () async {
      final r = await Rig(
              claims: FakeClaimRepository()
                ..writeError = FirebaseException(plugin: 'f', code: 'permission-denied'))
          .start();
      expect(await r.p.createClaim(foundItem(), 'mavi anahtarlık var', claimantName: 'A'),
          isFalse);
      expect(r.p.error, contains('zaten talepte'));
    });

    test('CP-13 busy guard: yazarken ikinci çağrı yok sayılır', () async {
      final gate = Completer<void>();
      final r = await Rig(claims: FakeClaimRepository()..writeGate = gate).start();
      final first =
          r.p.createClaim(foundItem(), 'mavi anahtarlık var', claimantName: 'A');
      await Future<void>.delayed(Duration.zero);
      expect(r.p.busy, isTrue);
      expect(await r.p.createClaim(foundItem(id: 'i2'), 'mavi anahtarlık var', claimantName: 'A'),
          isFalse);
      gate.complete();
      expect(await first, isTrue);
      expect(r.p.busy, isFalse);
      expect(r.c.created, hasLength(1));
    });

    test('CP-14 geri çekme yalnız bekleyen talepte; bulan notu doğrulanır', () async {
      final r = await Rig().start();
      expect(await r.p.withdrawClaim(testClaim(status: ClaimStatus.approved)), isFalse);
      expect(await r.p.withdrawClaim(testClaim()), isTrue);
      expect(r.c.withdrawn, ['i1_u2']);
      expect(await r.p.setFinderNote(testClaim(), ''), isFalse);
      expect(await r.p.setFinderNote(testClaim(), '  uygun  görünüyor '), isTrue);
      expect(r.c.notes.single, ('i1_u2', 'uygun görünüyor'));
    });
  });

  group('Moderatör kararı', () {
    test('CP-15 onay: doğru argümanlar, not isteğe bağlı', () async {
      final r = await Rig().start(uid: 'm1', staff: true);
      expect(await r.p.approveClaim(testClaim()), isTrue);
      expect(r.c.approved.single, ('i1_u2', 'm1', null));
      expect(await r.p.approveClaim(testClaim(), note: 'Kanıt uygun'), isTrue);
      expect(r.c.approved.last.$3, 'Kanıt uygun');
    });

    test('CP-16 onay: kısa not reddedilir; karara bağlanmış talep onaylanmaz', () async {
      final r = await Rig().start(uid: 'm1', staff: true);
      expect(await r.p.approveClaim(testClaim(), note: 'ab'), isFalse);
      expect(await r.p.approveClaim(testClaim(status: ClaimStatus.approved)), isFalse);
      expect(r.c.approved, isEmpty);
    });

    test('CP-17 staff olmayan karar veremez', () async {
      final r = await Rig().start();
      expect(await r.p.approveClaim(testClaim()), isFalse);
      expect(await r.p.rejectClaim(testClaim(), 'sebep var'), isFalse);
      expect(r.p.error, 'Bu işlem için yetkiniz yok.');
      expect(r.c.approved, isEmpty);
      expect(r.c.rejected, isEmpty);
    });

    test('CP-18 ret: gerekçe zorunlu (3–300)', () async {
      final r = await Rig().start(uid: 'm1', staff: true);
      expect(await r.p.rejectClaim(testClaim(), 'ab'), isFalse);
      expect(await r.p.rejectClaim(testClaim(), 'Kanıt yetersiz'), isTrue);
      expect(r.c.rejected.single, ('i1_u2', 'm1', 'Kanıt yetersiz'));
    });

    test('CP-19 onayda permission-denied: ilan başkasına verilmiş mesajı', () async {
      final r = await Rig(
              claims: FakeClaimRepository()
                ..writeError = FirebaseException(plugin: 'f', code: 'permission-denied'))
          .start(uid: 'm1', staff: true);
      expect(await r.p.approveClaim(testClaim()), isFalse);
      expect(r.p.error, contains('başka bir talebe'));
    });
  });

  group('Teslim', () {
    final when = DateTime(2026, 12, 25, 10);

    test('CP-20 plan: teslim noktası yöntemi nokta ister', () async {
      final r = await Rig().start();
      expect(await r.p.savePlan(testHandover(),
          method: HandoverMethod.dropOff, point: null, when: when), isFalse);
      expect(await r.p.savePlan(testHandover(),
          method: HandoverMethod.dropOff, point: point(active: false), when: when), isFalse);
      expect(r.p.error, 'Aktif bir teslim noktası seçin.');
      expect(r.h.plans, isEmpty);
    });

    test('CP-21 plan: geçmiş/boş zaman reddedilir', () async {
      final r = await Rig().start();
      expect(await r.p.savePlan(testHandover(),
          method: HandoverMethod.dropOff, point: point(), when: null), isFalse);
      expect(await r.p.savePlan(testHandover(),
          method: HandoverMethod.dropOff, point: point(), when: DateTime(2026, 12, 1)),
          isFalse);
    });

    test('CP-22 plan: geçerli kayıt noktayı ve adını yazar', () async {
      final r = await Rig().start();
      expect(await r.p.savePlan(testHandover(),
          method: HandoverMethod.dropOff, point: point(), when: when), isTrue);
      expect(r.h.plans.single, ('i1_u2', HandoverMethod.dropOff, 'p1', 'Belediye', when));
    });

    test('CP-23 plan: doğrudan buluşma nokta yazmaz', () async {
      final r = await Rig().start();
      expect(await r.p.savePlan(testHandover(),
          method: HandoverMethod.direct, point: point(), when: when), isTrue);
      expect(r.h.plans.single, ('i1_u2', HandoverMethod.direct, null, null, when));
    });

    test('CP-24 katılımcı olmayan plan yapamaz; kapanmış teslim değişmez', () async {
      final r = await Rig().start(uid: 'u9');
      expect(await r.p.savePlan(testHandover(),
          method: HandoverMethod.direct, point: null, when: when), isFalse);
      final r2 = await Rig().start();
      expect(await r2.p.savePlan(testHandover(status: HandoverStatus.completed),
          method: HandoverMethod.direct, point: null, when: when), isFalse);
      expect(r2.p.error, 'Bu teslimin planı artık değiştirilemez.');
    });

    test('CP-25 onay yalnız kendi tarafı için gönderilir', () async {
      final owner = await Rig().start(uid: 'u2');
      final h = testHandover(status: HandoverStatus.scheduled);
      expect(await owner.p.confirmMine(h), isTrue);
      expect(owner.h.confirms.single, ('i1_u2', false));
      final finder = await Rig().start(uid: 'u1');
      expect(await finder.p.confirmMine(h), isTrue);
      expect(finder.h.confirms.single, ('i1_u2', true));
    });

    test('CP-26 onay: katılımcı değil / plan yok → reddedilir', () async {
      final other = await Rig().start(uid: 'u9');
      expect(await other.p.confirmMine(testHandover(status: HandoverStatus.scheduled)),
          isFalse);
      final r = await Rig().start();
      expect(await r.p.confirmMine(testHandover()), isFalse);
      expect(r.p.error, 'Önce teslim planı kaydedilmeli.');
    });

    test('TK-1 doğrudan teslimde bulan kod girmeden onaylayamaz', () async {
      final finder = await Rig().start(uid: 'u1');
      final h = testHandover(
          status: HandoverStatus.scheduled, method: HandoverMethod.direct);
      expect(await finder.p.confirmMine(h), isFalse);
      expect(finder.p.error, '6 haneli teslim kodunu girin.');
      expect(finder.h.confirms, isEmpty);
      expect(await finder.p.confirmMine(h, code: '123456'), isTrue);
      expect(finder.h.codes.single, '123456');
    });

    test('TK-2 yanlış kod açık mesaj verir', () async {
      final finder = await Rig().start(uid: 'u1');
      finder.h.writeError = FirebaseException(
          plugin: 'cloud_firestore', code: 'permission-denied');
      final h = testHandover(
          status: HandoverStatus.scheduled, method: HandoverMethod.direct);
      expect(await finder.p.confirmMine(h, code: '000000'), isFalse);
      expect(finder.p.error,
          'Teslim kodu hatalı. Kodu eşyanın sahibinden isteyin.');
    });

    test('TK-3 kodu yalnız eşyanın sahibi alır', () async {
      final h = testHandover(
          status: HandoverStatus.scheduled, method: HandoverMethod.direct);
      final owner = await Rig().start(uid: 'u2');
      expect(await owner.p.receiptCode(h), '123456');
      final finder = await Rig().start(uid: 'u1');
      expect(await finder.p.receiptCode(h), isNull);
    });

    test('CP-27 doğrudan buluşma onayı yalnız staff ve planlı doğrudan teslimde', () async {
      final user = await Rig().start();
      final h = testHandover(status: HandoverStatus.scheduled, method: HandoverMethod.direct);
      expect(await user.p.approveDirect(h), isFalse);
      final staff = await Rig().start(uid: 'm1', staff: true);
      expect(await staff.p.approveDirect(testHandover(status: HandoverStatus.scheduled,
          method: HandoverMethod.dropOff)), isFalse);
      expect(await staff.p.approveDirect(h), isTrue);
      expect(staff.h.directApprovals, ['i1_u2']);
    });

    test('CP-28 tamamlama: hazır değilken reddedilir, hazırken yazılır', () async {
      final r = await Rig().start(uid: 'm1', staff: true);
      final notReady = testHandover(
          status: HandoverStatus.scheduled, method: HandoverMethod.dropOff, finderConfirmed: true);
      expect(await r.p.completeHandover(notReady), isFalse);
      expect(r.h.completed, isEmpty);
      final ready = testHandover(
          status: HandoverStatus.scheduled,
          method: HandoverMethod.dropOff,
          finderConfirmed: true,
          ownerConfirmed: true);
      expect(await r.p.completeHandover(ready), isTrue);
      expect(r.h.completed.single, ('i1_u2', 'm1'));
    });

    test('CP-29 tamamlama staff dışına kapalı', () async {
      final r = await Rig().start();
      final ready = testHandover(
          status: HandoverStatus.scheduled,
          method: HandoverMethod.dropOff,
          finderConfirmed: true,
          ownerConfirmed: true);
      expect(await r.p.completeHandover(ready), isFalse);
    });

    test('CP-30 iptal: gerekçe zorunlu; kapanmış teslim iptal edilemez', () async {
      final r = await Rig().start(uid: 'm1', staff: true);
      expect(await r.p.cancelHandover(testHandover(), 'ab'), isFalse);
      expect(await r.p.cancelHandover(testHandover(status: HandoverStatus.completed), 'Sebep var'),
          isFalse);
      expect(await r.p.cancelHandover(testHandover(), 'Taraflar vazgeçti'), isTrue);
      expect(r.h.cancelled.single, ('i1_u2', 'm1', 'Taraflar vazgeçti'));
    });
  });

  group('Eşleşmeler', () {
    test('CP-31 onayla/yoksay yalnız staff', () async {
      final user = await Rig().start();
      expect(await user.p.confirmMatch(testMatch()), isFalse);
      final staff = await Rig().start(uid: 'm1', staff: true);
      expect(await staff.p.confirmMatch(testMatch()), isTrue);
      expect(await staff.p.dismissMatch(testMatch(id: 'z')), isTrue);
      expect(staff.m.confirmed.single, ('l1_f1', 'm1'));
      expect(staff.m.dismissed.single, ('z', 'm1'));
    });

    Item lostItem({String id = 'l1', String owner = 'u1', String cat = 'cuzdan'}) => testItem(
        id: id, type: ItemType.lost, createdBy: owner, categoryId: cat);

    test('CP-32 suggestFor: eşiği geçenleri puan azalan yazar', () async {
      final r = await Rig().start(uid: 'm1', staff: true);
      final approved = lostItem();
      final good = testItem(id: 'f1', type: ItemType.found, createdBy: 'u3');
      final farCategory =
          testItem(id: 'f2', type: ItemType.found, createdBy: 'u3', categoryId: 'telefon');
      final sameType = testItem(id: 'l2', type: ItemType.lost, createdBy: 'u3');
      expect(await r.p.suggestFor(approved, [good, farCategory, sameType, approved]), isTrue);
      final saved = r.m.saved.single;
      expect(saved, hasLength(1));
      expect(saved.single.found.id, 'f1');
      expect(saved.single.lost.id, 'l1');
      expect(saved.single.score, greaterThanOrEqualTo(60));
      expect(saved.single.reasons, contains('category'));
    });

    test('CP-33 suggestFor: onaylanan bulunan ise kayıpla eşler; aynı sahibin ilanıyla eşlemez', () async {
      final r = await Rig().start(uid: 'm1', staff: true);
      final approved = testItem(id: 'f1', type: ItemType.found, createdBy: 'u3');
      final lostOther = lostItem(owner: 'u1');
      final lostSame = lostItem(id: 'l9', owner: 'u3');
      await r.p.suggestFor(approved, [lostOther, lostSame]);
      expect(r.m.saved.single.single.lost.id, 'l1');
    });

    test('CP-34 suggestFor: hata fırlatmaz, false döner (onay geri alınmaz)', () async {
      final r = await Rig(matches: FakeMatchRepository()..writeError = Exception('x'))
          .start(uid: 'm1', staff: true);
      final ok = await r.p.suggestFor(lostItem(),
          [testItem(id: 'f1', type: ItemType.found, createdBy: 'u3')]);
      expect(ok, isFalse);
    });

    test('CP-35 suggestFor: aday yoksa yazmaz', () async {
      final r = await Rig().start(uid: 'm1', staff: true);
      expect(await r.p.suggestFor(lostItem(), const []), isTrue);
      expect(r.m.saved, isEmpty);
    });
  });
}

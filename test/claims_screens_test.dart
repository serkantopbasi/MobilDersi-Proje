import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/models/claim_models.dart';
import 'package:mobil_ders_projesi/models/item.dart';
import 'package:mobil_ders_projesi/models/reference_models.dart';
import 'package:mobil_ders_projesi/providers/claims_provider.dart';
import 'package:mobil_ders_projesi/providers/items_provider.dart';
import 'package:mobil_ders_projesi/providers/reference_provider.dart';
import 'package:mobil_ders_projesi/screens/claims/claim_form_screen.dart';
import 'package:mobil_ders_projesi/screens/claims/claims_screen.dart';
import 'package:mobil_ders_projesi/screens/claims/handover_screen.dart';
import 'package:mobil_ders_projesi/screens/claims/match_suggestions_screen.dart';
import 'package:mobil_ders_projesi/screens/items/item_detail_screen.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/fake_claim_repositories.dart';
import 'helpers/fake_item_repository.dart';
import 'helpers/fake_reference_repository.dart';
import 'helpers/pump_app.dart';

class Env {
  Env(this.claimRepo, this.matchRepo, this.handoverRepo, this.claims);
  final FakeClaimRepository claimRepo;
  final FakeMatchRepository matchRepo;
  final FakeHandoverRepository handoverRepo;
  final ClaimsProvider claims;
}

Future<Env> pump(
  WidgetTester t,
  Widget screen, {
  UserRole role = UserRole.user,
  String uid = 'u2',
  FakeClaimRepository? claimRepo,
  FakeMatchRepository? matchRepo,
  FakeHandoverRepository? handoverRepo,
  FakeItemRepository? itemRepo,
  ReferenceProvider? ref,
  double scale = 1,
}) async {
  t.view.physicalSize = const Size(800, 1600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final cr = claimRepo ?? FakeClaimRepository();
  final mr = matchRepo ?? FakeMatchRepository();
  final hr = handoverRepo ?? FakeHandoverRepository();
  final claims = ClaimsProvider(cr, mr, hr);
  final staff = role == UserRole.moderator || role == UserRole.admin;
  if (role != UserRole.viewer) claims.start(uid, isStaff: staff);
  final items = ItemsProvider(itemRepo ?? FakeItemRepository())
    ..start(uid, isStaff: staff);
  final auth = FakeAuthProvider()..profile = testUser(role: role, uid: uid);
  await t.pumpWidget(
      wrapAll(screen, auth, claims: claims, items: items, ref: ref, textScale: scale));
  await t.pumpAndSettle();
  return Env(cr, mr, hr, claims);
}

const kale = District(id: 'kale', name: 'Kale', isActive: true);
DropOffPoint pt(String id, String name, {bool on = true}) => DropOffPoint(
    id: id,
    name: name,
    type: DropOffType.municipality,
    districtId: 'kale',
    address: '$name adresi',
    isActive: on);

Item found({String id = 'i1', String owner = 'u1', ItemStatus status = ItemStatus.active}) =>
    testItem(id: id, type: ItemType.found, createdBy: owner, status: status, title: 'Bulunan cüzdan');

void main() {
  group('Talep formu (S-14)', () {
    testWidgets('CF-1 boş gönder: hata, istek yok', (t) async {
      final e = await pump(t, ClaimFormScreen(item: found()));
      await t.tap(find.text('Talebi gönder'));
      await t.pumpAndSettle();
      expect(find.text('Kanıt gerekli.'), findsOneWidget);
      expect(e.claimRepo.created, isEmpty);
    });

    testWidgets('CF-2 kısa kanıt ve hassas veri hatası', (t) async {
      final e = await pump(t, ClaimFormScreen(item: found()));
      await t.enterText(find.byType(TextFormField), 'kısa');
      await t.tap(find.text('Talebi gönder'));
      await t.pumpAndSettle();
      expect(find.text('Kanıt 10–500 karakter olmalı.'), findsOneWidget);
      await t.enterText(find.byType(TextFormField), 'Telefonum 0532 123 45 67 olan cüzdan');
      await t.tap(find.text('Talebi gönder'));
      await t.pumpAndSettle();
      expect(find.text('Kimlik, kart, IBAN veya telefon numarası yazmayın.'),
          findsWidgets);
      expect(e.claimRepo.created, isEmpty);
    });

    testWidgets('CF-3 geçerli gönderim: doğru ClaimDraft, Taleplerim açılır', (t) async {
      final e = await pump(t, ClaimFormScreen(item: found()));
      await t.enterText(find.byType(TextFormField), 'İçinde mavi bir anahtarlık var.');
      await t.tap(find.text('Talebi gönder'));
      await t.pumpAndSettle();
      final (d, itemId, uid, name) = e.claimRepo.created.single;
      expect(d.evidence, 'İçinde mavi bir anahtarlık var.');
      expect(itemId, 'i1');
      expect(uid, 'u2');
      expect(name, 'Ayşe Yılmaz');
      expect(find.byType(ClaimsScreen), findsOneWidget);
    });

    testWidgets('CF-4 sabit uyarı kutusu görünür', (t) async {
      await pump(t, ClaimFormScreen(item: found()));
      expect(find.textContaining('yalnızca sahibinin bileceği'), findsOneWidget);
    });

    testWidgets('CF-5 repo hatası: hata bandı, form açık kalır', (t) async {
      final e = await pump(
          t, ClaimFormScreen(item: found()),
          claimRepo: FakeClaimRepository()
            ..writeError = FirebaseException(plugin: 'f', code: 'unavailable'));
      await t.enterText(find.byType(TextFormField), 'İçinde mavi bir anahtarlık var.');
      await t.tap(find.text('Talebi gönder'));
      await t.pumpAndSettle();
      expect(find.text('İnternet bağlantısı yok. Bağlantınızı kontrol edin.'),
          findsOneWidget);
      expect(find.byType(ClaimFormScreen), findsOneWidget);
      expect(e.claims.busy, isFalse);
    });

    testWidgets('CF-6 yazı %200, 320 genişlik: taşma yok', (t) async {
      await pump(t, ClaimFormScreen(item: found()), scale: 2);
      expect(t.takeException(), isNull);
    });
  });

  group('Taleplerim / Gelen talepler (S-15)', () {
    testWidgets('CS-1 boş durumlar', (t) async {
      await pump(t, const ClaimsScreen());
      expect(find.text('Henüz talep yok.'), findsOneWidget);
      await t.tap(find.text('Gelen talepler'));
      await t.pumpAndSettle();
      expect(find.text('Henüz gelen talep yok.'), findsOneWidget);
    });

    testWidgets('CS-2 yükleniyor göstergesi', (t) async {
      final gate = Completer<void>();
      t.view.physicalSize = const Size(800, 1600);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final claims = ClaimsProvider(FakeClaimRepository()..streamGate = gate,
          FakeMatchRepository(), FakeHandoverRepository())
        ..start('u2', isStaff: false);
      final auth = FakeAuthProvider()..profile = testUser(uid: 'u2');
      await t.pumpWidget(wrapAll(const ClaimsScreen(), auth, claims: claims));
      await t.pump();
      expect(find.byType(CircularProgressIndicator), findsWidgets);
      gate.complete();
      await t.pumpAndSettle();
    });

    testWidgets('CS-3 hata + yeniden dene', (t) async {
      await pump(t, const ClaimsScreen(),
          claimRepo: FakeClaimRepository()..streamError = true);
      expect(find.text('Yeniden dene'), findsWidgets);
    });

    testWidgets('CS-4 taleplerim: durum rozetleri, geri çek onayı', (t) async {
      final e = await pump(t, const ClaimsScreen(),
          claimRepo: FakeClaimRepository(mine: [
            testClaim(id: 'a', itemTitle: 'A eşyası'),
            testClaim(id: 'b', itemTitle: 'B eşyası', status: ClaimStatus.rejected, decisionNote: 'Kanıt yetersiz'),
            testClaim(id: 'c', itemTitle: 'C eşyası', status: ClaimStatus.approved),
          ]));
      expect(find.text('Beklemede'), findsOneWidget);
      expect(find.text('Reddedildi'), findsOneWidget);
      expect(find.text('Onaylandı'), findsOneWidget);
      expect(find.text('Ret gerekçesi: Kanıt yetersiz'), findsOneWidget);
      // Yalnız onaylıda "Teslim planı", yalnız bekleyende "Geri çek".
      expect(find.text('Teslim planı'), findsOneWidget);
      expect(find.text('Geri çek'), findsOneWidget);
      await t.tap(find.text('Geri çek'));
      await t.pumpAndSettle();
      expect(find.text('Talep geri çekilsin mi?'), findsOneWidget);
      await t.tap(find.text('Vazgeç'));
      await t.pumpAndSettle();
      expect(e.claimRepo.withdrawn, isEmpty);
      await t.tap(find.text('Geri çek'));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(FilledButton, 'Geri çek'));
      await t.pumpAndSettle();
      expect(e.claimRepo.withdrawn, ['a']);
    });

    testWidgets('CS-5 gelen talepler: kanıt görünür, not yaz kaydeder, sayaç etikette', (t) async {
      final e = await pump(t, const ClaimsScreen(initialTab: 1),
          uid: 'u1',
          claimRepo: FakeClaimRepository(incoming: [testClaim()]));
      expect(find.text('Gelen talepler (1)'), findsOneWidget);
      expect(find.textContaining('mavi bir anahtarlık'), findsOneWidget);
      expect(find.text('Moderatör kararı bekleniyor.'), findsOneWidget);
      await t.tap(find.text('Not yaz'));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(FilledButton, 'Kaydet'));
      await t.pumpAndSettle();
      expect(find.text('Not gerekli.'), findsOneWidget);
      await t.enterText(find.byType(TextFormField), 'Tarif uyuyor');
      await t.tap(find.widgetWithText(FilledButton, 'Kaydet'));
      await t.pumpAndSettle();
      expect(e.claimRepo.notes.single, ('i1_u2', 'Tarif uyuyor'));
    });

    testWidgets('CS-6 gelen talepte kanıt başkasının "taleplerim"inde gösterilmez', (t) async {
      await pump(t, const ClaimsScreen(),
          claimRepo: FakeClaimRepository(mine: [testClaim()]));
      expect(find.textContaining('mavi bir anahtarlık'), findsNothing);
    });

    testWidgets('CS-7 "Teslim planı" teslim ekranını açar', (t) async {
      await pump(t, const ClaimsScreen(),
          claimRepo: FakeClaimRepository(mine: [testClaim(status: ClaimStatus.approved)]),
          handoverRepo: FakeHandoverRepository(mine: [testHandover()]));
      await t.tap(find.text('Teslim planı'));
      await t.pumpAndSettle();
      expect(find.byType(HandoverScreen), findsOneWidget);
    });

    testWidgets('CS-8 yazı %200: taşma yok', (t) async {
      await pump(t, const ClaimsScreen(),
          claimRepo: FakeClaimRepository(mine: [testClaim(status: ClaimStatus.approved)]),
          scale: 2);
      expect(t.takeException(), isNull);
    });
  });

  group('Teslim planı (S-16)', () {
    ReferenceProvider ref() => ReferenceProvider(FakeReferenceRepository(
        districts: [kale], points: [pt('p1', 'Belediye'), pt('p2', 'Pasif', on: false)]))
      ..start();

    testWidgets('H-1 kayıt yoksa "bulunamadı"', (t) async {
      await pump(t, const HandoverScreen(handoverId: 'yok'));
      expect(find.text('Teslim kaydı bulunamadı.'), findsOneWidget);
    });

    testWidgets('H-2 planlanıyor: durum şeridi, onay anahtarları kapalı', (t) async {
      await pump(t, const HandoverScreen(handoverId: 'i1_u2'),
          ref: ref(), handoverRepo: FakeHandoverRepository(mine: [testHandover()]));
      expect(find.text('Planlanıyor'), findsWidgets);
      expect(find.text('Tamamlandı'), findsOneWidget);
      expect(find.text('Onay için önce planı kaydedin.'), findsOneWidget);
      for (final s in t.widgetList<Switch>(find.byType(Switch))) {
        expect(s.onChanged, isNull);
      }
    });

    testWidgets('H-3 yöntem değişince alanlar değişir; doğrudan uyarı', (t) async {
      await pump(t, const HandoverScreen(handoverId: 'i1_u2'),
          ref: ref(), handoverRepo: FakeHandoverRepository(mine: [testHandover()]));
      expect(find.text('Teslim noktası'), findsWidgets);
      expect(find.text('Doğrudan buluşma moderatör onayı gerektirir.'), findsNothing);
      await t.tap(find.text('Doğrudan buluşma'));
      await t.pumpAndSettle();
      expect(find.text('Doğrudan buluşma moderatör onayı gerektirir.'), findsOneWidget);
    });

    testWidgets('H-4 zaman seçmeden kaydet: hata, istek yok', (t) async {
      final e = await pump(t, const HandoverScreen(handoverId: 'i1_u2'),
          ref: ref(), handoverRepo: FakeHandoverRepository(mine: [testHandover()]));
      await t.tap(find.text('Doğrudan buluşma'));
      await t.pumpAndSettle();
      await t.tap(find.text('Planı kaydet'));
      await t.pumpAndSettle();
      expect(find.text('Teslim zamanı seçin.'), findsOneWidget);
      expect(e.handoverRepo.plans, isEmpty);
    });

    testWidgets('H-5 kayıtlı plan forma yüklenir ve yeniden kaydedilir', (t) async {
      final when = DateTime.now().add(const Duration(days: 3));
      final e = await pump(t, const HandoverScreen(handoverId: 'i1_u2'),
          ref: ref(),
          handoverRepo: FakeHandoverRepository(mine: [
            testHandover(
                status: HandoverStatus.scheduled,
                method: HandoverMethod.dropOff,
                pointId: 'p1',
                pointName: 'Belediye',
                scheduledAt: when)
          ]));
      await t.tap(find.text('Planı kaydet'));
      await t.pumpAndSettle();
      final (id, method, pointId, pointName, at) = e.handoverRepo.plans.single;
      expect(id, 'i1_u2');
      expect(method, HandoverMethod.dropOff);
      expect(pointId, 'p1');
      expect(pointName, 'Belediye');
      expect(at, when);
    });

    testWidgets('H-6 yalnız KENDİ onay anahtarı etkin (sahibi)', (t) async {
      final e = await pump(t, const HandoverScreen(handoverId: 'i1_u2'),
          uid: 'u2',
          ref: ref(),
          handoverRepo: FakeHandoverRepository(mine: [
            testHandover(
                status: HandoverStatus.scheduled,
                method: HandoverMethod.direct,
                scheduledAt: DateTime(2030))
          ]));
      final switches = t.widgetList<Switch>(find.byType(Switch)).toList();
      expect(switches[0].onChanged, isNull); // bulan
      expect(switches[1].onChanged, isNotNull); // sahibi = u2
      await t.tap(find.byType(Switch).at(1));
      await t.pumpAndSettle();
      expect(e.handoverRepo.confirms.single, ('i1_u2', false));
    });

    testWidgets('H-7 bulan kendi tarafını onaylar', (t) async {
      final e = await pump(t, const HandoverScreen(handoverId: 'i1_u2'),
          uid: 'u1',
          ref: ref(),
          handoverRepo: FakeHandoverRepository(mine: [
            testHandover(
                status: HandoverStatus.scheduled,
                method: HandoverMethod.dropOff,
                scheduledAt: DateTime(2030))
          ]));
      await t.tap(find.byType(Switch).at(0));
      await t.pumpAndSettle();
      expect(e.handoverRepo.confirms.single, ('i1_u2', true));
    });

    testWidgets('H-8 onaylanmış taraf anahtarı kilitlenir', (t) async {
      await pump(t, const HandoverScreen(handoverId: 'i1_u2'),
          uid: 'u2',
          ref: ref(),
          handoverRepo: FakeHandoverRepository(mine: [
            testHandover(
                status: HandoverStatus.scheduled,
                method: HandoverMethod.dropOff,
                scheduledAt: DateTime(2030),
                ownerConfirmed: true)
          ]));
      expect(t.widget<Switch>(find.byType(Switch).at(1)).onChanged, isNull);
      expect(find.text('Onaylandı'), findsOneWidget);
    });

    testWidgets('H-9 doğrudan buluşma: moderatör onayı bekliyor/verildi', (t) async {
      await pump(t, const HandoverScreen(handoverId: 'i1_u2'),
          ref: ref(),
          handoverRepo: FakeHandoverRepository(mine: [
            testHandover(
                status: HandoverStatus.scheduled,
                method: HandoverMethod.direct,
                scheduledAt: DateTime(2030))
          ]));
      expect(find.text('Buluşma moderatör onayı bekliyor'), findsOneWidget);
    });

    testWidgets('H-10 tamamlanmış teslim salt okunur', (t) async {
      await pump(t, const HandoverScreen(handoverId: 'i1_u2'),
          ref: ref(),
          handoverRepo: FakeHandoverRepository(mine: [
            testHandover(
                status: HandoverStatus.completed,
                method: HandoverMethod.dropOff,
                pointName: 'Belediye',
                scheduledAt: DateTime(2030),
                finderConfirmed: true,
                ownerConfirmed: true)
          ]));
      expect(find.text('Teslim tamamlandı.'), findsOneWidget);
      expect(find.text('Planı kaydet'), findsNothing);
      expect(find.text('Teslim noktası: Belediye'), findsOneWidget);
      for (final s in t.widgetList<Switch>(find.byType(Switch))) {
        expect(s.onChanged, isNull);
      }
    });

    testWidgets('H-11 katılımcı olmayan düzenleyemez', (t) async {
      await pump(t, const HandoverScreen(handoverId: 'i1_u2'),
          uid: 'u9',
          role: UserRole.moderator,
          ref: ref(),
          handoverRepo: FakeHandoverRepository(open: [testHandover()]));
      expect(find.text('Planı kaydet'), findsNothing);
      expect(find.text('Henüz plan yapılmadı.'), findsOneWidget);
    });

    testWidgets('H-12 yazı %200: taşma yok', (t) async {
      await pump(t, const HandoverScreen(handoverId: 'i1_u2'),
          ref: ref(), scale: 2, handoverRepo: FakeHandoverRepository(mine: [testHandover()]));
      expect(t.takeException(), isNull);
    });
  });

  group('Eşleşme önerileri (S-13)', () {
    testWidgets('MS-1 boş durum', (t) async {
      await pump(t, const MatchSuggestionsScreen());
      expect(find.text('Henüz eşleşme önerisi yok.'), findsOneWidget);
    });

    testWidgets('MS-2 puan metni, nedenler; yoksayılan gizli', (t) async {
      await pump(t, const MatchSuggestionsScreen(),
          matchRepo: FakeMatchRepository(forOwner: [
            testMatch(score: 110),
            testMatch(id: 'x', status: MatchStatus.dismissed),
          ]));
      expect(find.text('%100 uyum'), findsOneWidget);
      expect(find.text('Aynı kategori'), findsOneWidget);
      expect(find.text('Kayıp ilanınız: Siyah cüzdan'), findsOneWidget);
      expect(find.text('Bulunan cüzdan'), findsOneWidget);
    });

    testWidgets('MS-3 karta dokununca bulunan ilan açılır', (t) async {
      await pump(t, const MatchSuggestionsScreen(),
          matchRepo: FakeMatchRepository(forOwner: [testMatch()]));
      await t.tap(find.text('Bulunan cüzdan'));
      await t.pumpAndSettle();
      expect(find.byType(ItemDetailScreen), findsOneWidget);
      expect(find.text('İlan bulunamadı.'), findsOneWidget); // ilan yayında değil
    });

    testWidgets('MS-4 hata + yeniden dene', (t) async {
      await pump(t, const MatchSuggestionsScreen(),
          matchRepo: FakeMatchRepository()..streamError = true);
      expect(find.text('Yeniden dene'), findsOneWidget);
    });
  });

  group('İlan detayı: "Bu benim" (S-07)', () {
    Future<Env> detail(WidgetTester t,
            {UserRole role = UserRole.user,
            String uid = 'u2',
            Item? item,
            List<Claim> mine = const [],
            List<Claim> incoming = const []}) =>
        pump(t, const ItemDetailScreen(itemId: 'i1'),
            role: role,
            uid: uid,
            itemRepo: FakeItemRepository(active: [item ?? found()]),
            claimRepo: FakeClaimRepository(mine: mine, incoming: incoming));

    testWidgets('BB-1 başkasının bulunan, yayındaki ilanında görünür ve forma gider', (t) async {
      await detail(t);
      expect(find.text('Bu benim'), findsOneWidget);
      await t.tap(find.text('Bu benim'));
      await t.pumpAndSettle();
      expect(find.byType(ClaimFormScreen), findsOneWidget);
    });

    testWidgets('BB-2 ilan sahibine görünmez', (t) async {
      await detail(t, uid: 'u1');
      expect(find.text('Bu benim'), findsNothing);
    });

    testWidgets('BB-3 viewer talep açamaz', (t) async {
      await detail(t, role: UserRole.viewer);
      expect(find.text('Bu benim'), findsNothing);
    });

    testWidgets('BB-4 kayıp ilanında görünmez', (t) async {
      await detail(t, item: testItem(id: 'i1', type: ItemType.lost, createdBy: 'u1'));
      expect(find.text('Bu benim'), findsNothing);
    });

    testWidgets('BB-5 moderatör/yönetici de talep açabilir (kural: user/moderator/admin)', (t) async {
      await detail(t, role: UserRole.moderator);
      expect(find.text('Bu benim'), findsOneWidget);
    });

    testWidgets('BB-6 mevcut talep varsa buton yerine durum rozeti', (t) async {
      await detail(t, mine: [testClaim(status: ClaimStatus.pending)]);
      expect(find.text('Bu benim'), findsNothing);
      expect(find.text('Talebiniz:'), findsOneWidget);
      expect(find.text('Beklemede'), findsOneWidget);
      await t.tap(find.text('Taleplerim'));
      await t.pumpAndSettle();
      expect(find.byType(ClaimsScreen), findsOneWidget);
    });

    testWidgets('BB-7 sahibi: gelen talepler bağlantısı', (t) async {
      await detail(t, uid: 'u1', incoming: [testClaim()]);
      expect(find.text('Gelen talepler (1)'), findsOneWidget);
      await t.tap(find.text('Gelen talepler (1)'));
      await t.pumpAndSettle();
      expect(find.byType(ClaimsScreen), findsOneWidget);
    });

    testWidgets('BB-8 süresi dolmuş ilanda görünmez', (t) async {
      await detail(t, item: testItem(id: 'i1', type: ItemType.found, createdBy: 'u1',
          expiresAt: DateTime(2020)));
      expect(find.text('Bu benim'), findsNothing);
    });
  });
}

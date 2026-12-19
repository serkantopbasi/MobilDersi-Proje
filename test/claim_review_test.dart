import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/models/claim_models.dart';
import 'package:mobil_ders_projesi/models/item.dart';
import 'package:mobil_ders_projesi/providers/claims_provider.dart';
import 'package:mobil_ders_projesi/providers/items_provider.dart';
import 'package:mobil_ders_projesi/screens/items/item_detail_screen.dart';
import 'package:mobil_ders_projesi/screens/moderation/moderation_screen.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/fake_claim_repositories.dart';
import 'helpers/fake_item_repository.dart';
import 'helpers/pump_app.dart';

class Env {
  Env(this.cr, this.mr, this.hr, this.ir, this.claims);
  final FakeClaimRepository cr;
  final FakeMatchRepository mr;
  final FakeHandoverRepository hr;
  final FakeItemRepository ir;
  final ClaimsProvider claims;
}

Future<Env> pump(
  WidgetTester t,
  Widget screen, {
  UserRole role = UserRole.moderator,
  FakeClaimRepository? cr,
  FakeMatchRepository? mr,
  FakeHandoverRepository? hr,
  FakeItemRepository? ir,
  double scale = 1,
}) async {
  t.view.physicalSize = const Size(800, 1800);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  cr ??= FakeClaimRepository();
  mr ??= FakeMatchRepository();
  hr ??= FakeHandoverRepository();
  ir ??= FakeItemRepository();
  final claims = ClaimsProvider(cr, mr, hr)..start('m1', isStaff: true);
  final items = ItemsProvider(ir)..start('m1', isStaff: true);
  final auth = FakeAuthProvider()..profile = testUser(role: role, uid: 'm1');
  await t.pumpWidget(wrapAll(screen, auth, claims: claims, items: items, textScale: scale));
  await t.pumpAndSettle();
  return Env(cr, mr, hr, ir, claims);
}

Future<void> openTab(WidgetTester t, String label) async {
  await t.tap(find.textContaining(label).first);
  await t.pumpAndSettle();
}

Handover ready({HandoverMethod m = HandoverMethod.dropOff, bool direct = false}) =>
    testHandover(
        status: HandoverStatus.scheduled,
        method: m,
        pointName: 'Belediye',
        scheduledAt: DateTime(2030),
        finderConfirmed: true,
        ownerConfirmed: true,
        directApproved: direct);

void main() {
  group('Moderasyon merkezi', () {
    testWidgets('MH-1 dört sekme ve bekleyen sayıları', (t) async {
      await pump(t, const ModerationScreen(),
          cr: FakeClaimRepository(pending: [testClaim(), testClaim(id: 'b')]),
          mr: FakeMatchRepository(suggested: [testMatch()]),
          hr: FakeHandoverRepository(open: [testHandover()]));
      expect(find.text('İlanlar'), findsOneWidget);
      expect(find.text('Talepler (2)'), findsOneWidget);
      expect(find.text('Eşleşmeler (1)'), findsOneWidget);
      expect(find.text('Teslimler (1)'), findsOneWidget);
    });

    testWidgets('MH-2 sayı yoksa yalnız etiket', (t) async {
      await pump(t, const ModerationScreen());
      expect(find.text('Talepler'), findsOneWidget);
      expect(find.text('Teslimler'), findsOneWidget);
    });

    testWidgets('MH-3 viewer/user erişemez (RoleGuard)', (t) async {
      await pump(t, const ModerationScreen(), role: UserRole.user);
      expect(find.text('Bu sayfaya erişim izniniz yok.'), findsOneWidget);
      expect(find.text('Talepler'), findsNothing);
    });

    testWidgets('MH-4 yazı %200: taşma yok', (t) async {
      await pump(t, const ModerationScreen(), scale: 2,
          cr: FakeClaimRepository(pending: [testClaim()]));
      expect(t.takeException(), isNull);
    });
  });

  group('Talepler (S-22)', () {
    testWidgets('CR-1 boş kuyruk', (t) async {
      await pump(t, const ModerationScreen());
      await openTab(t, 'Talepler');
      expect(find.text('Bekleyen talep yok.'), findsOneWidget);
    });

    testWidgets('CR-2 en eski önce; kanıt ve bulan notu görünür', (t) async {
      await pump(t, const ModerationScreen(),
          cr: FakeClaimRepository(pending: [
            testClaim(id: 'yeni', itemTitle: 'Yeni talep', createdAt: DateTime(2026, 12, 18)),
            testClaim(id: 'eski', itemTitle: 'Eski talep', finderNote: 'Uyuyor',
                createdAt: DateTime(2026, 12, 1)),
          ]));
      await openTab(t, 'Talepler');
      expect(t.getTopLeft(find.text('Eski talep')).dy,
          lessThan(t.getTopLeft(find.text('Yeni talep')).dy));
      expect(find.text('Bulan notu: Uyuyor'), findsOneWidget);
      expect(find.textContaining('Kanıt: İçinde mavi'), findsWidgets);
    });

    testWidgets('CR-3 onay: önce onay penceresi, vazgeçince yazılmaz', (t) async {
      final e = await pump(t, const ModerationScreen(),
          cr: FakeClaimRepository(pending: [testClaim()]));
      await openTab(t, 'Talepler');
      await t.tap(find.widgetWithText(FilledButton, 'Onayla'));
      await t.pumpAndSettle();
      expect(find.text('Talep onaylansın mı?'), findsOneWidget);
      await t.tap(find.text('Vazgeç'));
      await t.pumpAndSettle();
      expect(e.cr.approved, isEmpty);
      await t.tap(find.widgetWithText(FilledButton, 'Onayla'));
      await t.pumpAndSettle();
      await t.tap(find.descendant(
          of: find.byType(AlertDialog), matching: find.widgetWithText(FilledButton, 'Onayla')));
      await t.pumpAndSettle();
      expect(e.cr.approved.single, ('i1_u2', 'm1', null));
    });

    testWidgets('CR-4 ret: gerekçe zorunlu', (t) async {
      final e = await pump(t, const ModerationScreen(),
          cr: FakeClaimRepository(pending: [testClaim()]));
      await openTab(t, 'Talepler');
      await t.tap(find.widgetWithText(OutlinedButton, 'Reddet'));
      await t.pumpAndSettle();
      await t.tap(find.descendant(
          of: find.byType(AlertDialog), matching: find.widgetWithText(FilledButton, 'Reddet')));
      await t.pumpAndSettle();
      expect(find.text('Gerekçe gerekli.'), findsOneWidget);
      expect(e.cr.rejected, isEmpty);
      await t.enterText(find.byType(TextFormField), 'Kanıt yetersiz');
      await t.tap(find.descendant(
          of: find.byType(AlertDialog), matching: find.widgetWithText(FilledButton, 'Reddet')));
      await t.pumpAndSettle();
      expect(e.cr.rejected.single, ('i1_u2', 'm1', 'Kanıt yetersiz'));
    });

    testWidgets('CR-5 onayda yetki hatası: "başka bir talebe" mesajı', (t) async {
      await pump(t, const ModerationScreen(),
          cr: FakeClaimRepository(pending: [testClaim()])
            ..writeError = FirebaseException(plugin: 'f', code: 'permission-denied'));
      await openTab(t, 'Talepler');
      await t.tap(find.widgetWithText(FilledButton, 'Onayla'));
      await t.pumpAndSettle();
      await t.tap(find.descendant(
          of: find.byType(AlertDialog), matching: find.widgetWithText(FilledButton, 'Onayla')));
      await t.pumpAndSettle();
      expect(find.textContaining('başka bir talebe'), findsOneWidget);
    });
  });

  group('Eşleşmeler', () {
    testWidgets('MR-1 boş', (t) async {
      await pump(t, const ModerationScreen());
      await openTab(t, 'Eşleşmeler');
      expect(find.text('Bekleyen eşleşme yok.'), findsOneWidget);
    });

    testWidgets('MR-2 puan azalan; onayla ve yoksay', (t) async {
      final e = await pump(t, const ModerationScreen(),
          mr: FakeMatchRepository(suggested: [
            testMatch(id: 'dusuk', score: 65),
            testMatch(id: 'yuksek', score: 105),
          ]));
      await openTab(t, 'Eşleşmeler');
      expect(t.getTopLeft(find.text('%95 uyum')).dy,
          lessThan(t.getTopLeft(find.text('%59 uyum')).dy));
      await t.tap(find.widgetWithText(FilledButton, 'Onayla').first);
      await t.pumpAndSettle();
      expect(e.mr.confirmed.single, ('yuksek', 'm1'));
      await t.tap(find.widgetWithText(OutlinedButton, 'Yoksay').first);
      await t.pumpAndSettle();
      expect(e.mr.dismissed, hasLength(1));
    });
  });

  group('Teslimler (S-23)', () {
    testWidgets('HR-1 boş', (t) async {
      await pump(t, const ModerationScreen());
      await openTab(t, 'Teslimler');
      expect(find.text('Açık teslim yok.'), findsOneWidget);
    });

    testWidgets('HR-2 plan yoksa bilgi; tamamla/doğrudan onay düğmesi yok, iptal var', (t) async {
      await pump(t, const ModerationScreen(),
          hr: FakeHandoverRepository(open: [testHandover()]));
      await openTab(t, 'Teslimler');
      expect(find.text('Taraflar henüz plan yapmadı.'), findsOneWidget);
      expect(find.text('Teslimi tamamla'), findsNothing);
      expect(find.text('Buluşmayı onayla'), findsNothing);
      expect(find.text('İptal et'), findsOneWidget);
    });

    testWidgets('HR-3 yalnız iki onay varsa "Teslimi tamamla" çıkar ve onay ister', (t) async {
      final e = await pump(t, const ModerationScreen(),
          hr: FakeHandoverRepository(open: [ready()]));
      await openTab(t, 'Teslimler');
      await t.tap(find.text('Teslimi tamamla'));
      await t.pumpAndSettle();
      expect(find.text('Teslim tamamlansın mı?'), findsOneWidget);
      await t.tap(find.widgetWithText(FilledButton, 'Tamamla'));
      await t.pumpAndSettle();
      expect(e.hr.completed.single, ('i1_u2', 'm1'));
    });

    testWidgets('HR-4 tek taraf onaylıysa tamamlanamaz', (t) async {
      await pump(t, const ModerationScreen(),
          hr: FakeHandoverRepository(open: [
            testHandover(
                status: HandoverStatus.scheduled,
                method: HandoverMethod.dropOff,
                finderConfirmed: true)
          ]));
      await openTab(t, 'Teslimler');
      expect(find.text('Teslimi tamamla'), findsNothing);
      expect(find.textContaining('Bulan onayı: var · Sahibi onayı: yok'), findsOneWidget);
    });

    testWidgets('HR-5 doğrudan buluşma: önce moderatör onayı, sonra tamamla', (t) async {
      final e = await pump(t, const ModerationScreen(),
          hr: FakeHandoverRepository(open: [ready(m: HandoverMethod.direct)]));
      await openTab(t, 'Teslimler');
      expect(find.text('Teslimi tamamla'), findsNothing);
      await t.tap(find.text('Buluşmayı onayla'));
      await t.pumpAndSettle();
      expect(e.hr.directApprovals, ['i1_u2']);
    });

    testWidgets('HR-6 doğrudan onaylıysa tamamla görünür, onay düğmesi gizlenir', (t) async {
      await pump(t, const ModerationScreen(),
          hr: FakeHandoverRepository(open: [ready(m: HandoverMethod.direct, direct: true)]));
      await openTab(t, 'Teslimler');
      expect(find.text('Teslimi tamamla'), findsOneWidget);
      expect(find.text('Buluşmayı onayla'), findsNothing);
    });

    testWidgets('HR-7 iptal: gerekçe zorunlu', (t) async {
      final e = await pump(t, const ModerationScreen(),
          hr: FakeHandoverRepository(open: [testHandover()]));
      await openTab(t, 'Teslimler');
      await t.tap(find.text('İptal et'));
      await t.pumpAndSettle();
      await t.tap(find.descendant(
          of: find.byType(AlertDialog), matching: find.widgetWithText(FilledButton, 'İptal et')));
      await t.pumpAndSettle();
      expect(find.text('Gerekçe gerekli.'), findsOneWidget);
      await t.enterText(find.byType(TextFormField), 'Taraflar vazgeçti');
      await t.tap(find.descendant(
          of: find.byType(AlertDialog), matching: find.widgetWithText(FilledButton, 'İptal et')));
      await t.pumpAndSettle();
      expect(e.hr.cancelled.single, ('i1_u2', 'm1', 'Taraflar vazgeçti'));
    });
  });

  group('İlan onayı → eşleşme önerisi', () {
    final pendingLost = testItem(
        id: 'l1', type: ItemType.lost, status: ItemStatus.pending, createdBy: 'u1');
    final activeFound =
        testItem(id: 'f1', type: ItemType.found, createdBy: 'u3', title: 'Bulunan cüzdan');

    testWidgets('IE-1 onay başarılı olunca uygun eşleşmeler yazılır', (t) async {
      final e = await pump(t, const ItemDetailScreen(itemId: 'l1'),
          ir: FakeItemRepository(pending: [pendingLost], active: [activeFound]));
      await t.tap(find.text('Onayla'));
      await t.pumpAndSettle();
      expect(e.ir.approved.single.$1, 'l1');
      final saved = e.mr.saved.single.single;
      expect(saved.lost.id, 'l1');
      expect(saved.found.id, 'f1');
    });

    testWidgets('IE-2 eşleşme yazımı başarısız olsa da onay geri alınmaz', (t) async {
      final e = await pump(t, const ItemDetailScreen(itemId: 'l1'),
          mr: FakeMatchRepository()..writeError = Exception('x'),
          ir: FakeItemRepository(pending: [pendingLost], active: [activeFound]));
      await t.tap(find.text('Onayla'));
      await t.pumpAndSettle();
      expect(e.ir.approved, hasLength(1));
      expect(e.mr.saved, isEmpty); // yazım denendi ve hata verdi; onay yine de duruyor
    });

    testWidgets('IE-3 onay başarısızsa eşleşme çağrılmaz', (t) async {
      final e = await pump(t, const ItemDetailScreen(itemId: 'l1'),
          ir: FakeItemRepository(pending: [pendingLost], active: [activeFound])
            ..writeError = FirebaseException(plugin: 'f', code: 'permission-denied'));
      await t.tap(find.text('Onayla'));
      await t.pumpAndSettle();
      expect(e.mr.saved, isEmpty);
    });

    testWidgets('IE-4 ret eşleşme üretmez', (t) async {
      final e = await pump(t, const ItemDetailScreen(itemId: 'l1'),
          ir: FakeItemRepository(pending: [pendingLost], active: [activeFound]));
      await t.tap(find.text('Reddet'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextFormField), 'Uygunsuz içerik');
      await t.tap(find.widgetWithText(FilledButton, 'Reddet'));
      await t.pumpAndSettle();
      expect(e.ir.rejected, hasLength(1));
      expect(e.mr.saved, isEmpty);
    });
  });
}

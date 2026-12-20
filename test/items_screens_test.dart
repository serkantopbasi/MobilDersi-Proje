import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/models/item.dart';
import 'package:mobil_ders_projesi/models/reference_models.dart';
import 'package:mobil_ders_projesi/providers/items_provider.dart';
import 'package:mobil_ders_projesi/providers/reference_provider.dart';
import 'package:mobil_ders_projesi/screens/home/dashboard_screen.dart';
import 'package:mobil_ders_projesi/screens/items/item_detail_screen.dart';
import 'package:mobil_ders_projesi/screens/items/items_screen.dart';
import 'package:mobil_ders_projesi/screens/items/my_items_screen.dart';
import 'package:mobil_ders_projesi/screens/moderation/moderation_screen.dart';
import 'package:mobil_ders_projesi/widgets/status_chip.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/fake_item_repository.dart';
import 'helpers/fake_reference_repository.dart';
import 'helpers/pump_app.dart';

FakeAuthProvider as(UserRole r) => FakeAuthProvider()..profile = testUser(role: r);

final refRepo = FakeReferenceRepository(
  categories: const [
    ItemCategory(id: 'cuzdan', name: 'Cüzdan', icon: 'wallet', order: 1, isActive: true),
    ItemCategory(id: 'telefon', name: 'Telefon', icon: 'phone', order: 2, isActive: true),
  ],
  districts: const [
    District(id: 'kale', name: 'Kale', isActive: true),
    District(id: 'yesil', name: 'Yeşilyurt', isActive: true),
  ],
);

Future<ItemsProvider> pump(
  WidgetTester t,
  Widget screen, {
  UserRole role = UserRole.user,
  FakeItemRepository? repo,
  double scale = 1,
}) async {
  t.view.physicalSize = const Size(800, 2400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final r = repo ?? FakeItemRepository();
  final items = ItemsProvider(r)
    ..start('u1', isStaff: role == UserRole.moderator || role == UserRole.admin);
  final ref = ReferenceProvider(refRepo)..start();
  await t.pumpWidget(wrapAll(screen, as(role), ref: ref, items: items, textScale: scale));
  await t.pumpAndSettle();
  return items;
}

void main() {
  group('İlanlar listesi (S-06)', () {
    final lost = testItem(id: 'l1', title: 'Siyah cüzdan');
    final lost2 = testItem(id: 'l2', title: 'Telefon kılıfı', categoryId: 'telefon', categoryName: 'Telefon', districtId: 'yesil', districtName: 'Yeşilyurt');
    final found = testItem(id: 'f1', type: ItemType.found, title: 'Bulunan anahtar');

    testWidgets('L-1 yükleniyor göstergesi', (t) async {
      final repo = FakeItemRepository()..streamGate = Completer<void>();
      final items = ItemsProvider(repo)..start('u1', isStaff: false);
      await t.pumpWidget(wrapAll(const ItemsScreen(), as(UserRole.user), items: items));
      await t.pump();
      expect(find.byType(CircularProgressIndicator), findsWidgets);
      repo.streamGate!.complete();
      await t.pumpAndSettle();
    });

    testWidgets('L-2 hiç ilan yoksa boş durum', (t) async {
      await pump(t, const ItemsScreen());
      expect(find.text('Henüz ilan yok.'), findsOneWidget);
      expect(find.text('Filtreleri temizle'), findsNothing);
    });

    testWidgets('L-3 hata + yeniden dene', (t) async {
      final repo = FakeItemRepository()..streamError = true;
      await pump(t, const ItemsScreen(), repo: repo);
      expect(find.text('Yeniden dene'), findsOneWidget);
      repo.streamError = false;
      repo.active = [lost];
      await t.tap(find.text('Yeniden dene'));
      await t.pumpAndSettle();
      expect(find.text('Siyah cüzdan'), findsOneWidget);
    });

    testWidgets('L-4 sekmeler ve sayılar; sekme ayrımı', (t) async {
      await pump(t, const ItemsScreen(),
          repo: FakeItemRepository(active: [lost, lost2, found]));
      expect(find.text('Kayıp (2)'), findsOneWidget);
      expect(find.text('Bulunan (1)'), findsOneWidget);
      expect(find.text('Siyah cüzdan'), findsOneWidget);
      expect(find.text('Bulunan anahtar'), findsNothing);
      await t.tap(find.text('Bulunan (1)'));
      await t.pumpAndSettle();
      expect(find.text('Bulunan anahtar'), findsOneWidget);
    });

    testWidgets('L-5 arama: sonuç daraltır; boşsa "filtreyle ilan bulunamadı" ve temizle', (t) async {
      await pump(t, const ItemsScreen(),
          repo: FakeItemRepository(active: [lost, lost2]));
      await t.enterText(find.byType(TextField), 'kılıf');
      await t.pumpAndSettle();
      expect(find.text('Telefon kılıfı'), findsOneWidget);
      expect(find.text('Siyah cüzdan'), findsNothing);
      await t.enterText(find.byType(TextField), 'olmayan şey');
      await t.pumpAndSettle();
      expect(find.text('Bu filtreyle ilan bulunamadı.'), findsOneWidget);
      await t.tap(find.text('Filtreleri temizle'));
      await t.pumpAndSettle();
      expect(find.text('Siyah cüzdan'), findsOneWidget);
      expect(find.text('Telefon kılıfı'), findsOneWidget);
    });

    testWidgets('L-6 filtre alt sayfası: kategori seç → rozet ve liste', (t) async {
      await pump(t, const ItemsScreen(),
          repo: FakeItemRepository(active: [lost, lost2]));
      await t.tap(find.byTooltip('Filtre'));
      await t.pumpAndSettle();
      await t.tap(find.text('Tüm kategoriler'));
      await t.pumpAndSettle();
      await t.tap(find.text('Telefon').last);
      await t.pumpAndSettle();
      await t.tap(find.text('Uygula'));
      await t.pumpAndSettle();
      expect(find.text('Telefon kılıfı'), findsOneWidget);
      expect(find.text('Siyah cüzdan'), findsNothing);
      expect(find.widgetWithText(Badge, '1'), findsOneWidget);
    });

    testWidgets('L-7 karta dokununca detay açılır', (t) async {
      await pump(t, const ItemsScreen(), repo: FakeItemRepository(active: [lost]));
      await t.tap(find.text('Siyah cüzdan'));
      await t.pumpAndSettle();
      expect(find.byType(ItemDetailScreen), findsOneWidget);
    });

    testWidgets('L-8 süresi geçen ilan listede yok', (t) async {
      final old = testItem(id: 'o', title: 'Eski ilan', expiresAt: DateTime(2020));
      await pump(t, const ItemsScreen(), repo: FakeItemRepository(active: [old]));
      expect(find.text('Eski ilan'), findsNothing);
    });

    testWidgets('L-9 yazı %200: taşma yok', (t) async {
      await pump(t, const ItemsScreen(),
          repo: FakeItemRepository(active: [lost, lost2]), scale: 2);
      expect(t.takeException(), isNull);
    });
  });

  group('İlanlarım (S-11)', () {
    testWidgets('M-1 boş durum', (t) async {
      await pump(t, const MyItemsScreen());
      expect(find.text('Henüz ilan vermediniz.'), findsOneWidget);
    });

    testWidgets('M-2 durum rozetleri ve bekleyen sayacı', (t) async {
      await pump(t, const MyItemsScreen(),
          repo: FakeItemRepository(mine: [
            testItem(id: '1', status: ItemStatus.pending, title: 'A ilanı'),
            testItem(id: '2', status: ItemStatus.rejected, title: 'B ilanı'),
            testItem(id: '3', status: ItemStatus.active, title: 'C ilanı'),
          ]));
      expect(find.text('Onay bekleyen: 1/5'), findsOneWidget);
      expect(find.text('Onay bekliyor'), findsOneWidget);
      expect(find.text('Reddedildi'), findsOneWidget);
      expect(find.text('Yayında'), findsOneWidget);
    });

    testWidgets('M-3 süresi dolmuş yayın "Süresi doldu" etiketi alır', (t) async {
      await pump(t, const MyItemsScreen(),
          repo: FakeItemRepository(
              mine: [testItem(status: ItemStatus.active, expiresAt: DateTime(2020))]));
      expect(find.text('Süresi doldu'), findsOneWidget);
      expect(find.text('Yayında'), findsNothing);
    });

    testWidgets('M-4 hata + yeniden dene', (t) async {
      await pump(t, const MyItemsScreen(), repo: FakeItemRepository()..streamError = true);
      expect(find.text('Yeniden dene'), findsOneWidget);
    });
  });

  group('Onay kuyruğu (S-21)', () {
    final p1 = testItem(id: 'yeni', status: ItemStatus.pending, title: 'Yeni ilan', createdAt: DateTime(2026, 12, 16));
    final p2 = testItem(id: 'eski', status: ItemStatus.pending, title: 'Eski ilan', createdAt: DateTime(2026, 12, 1));

    testWidgets('Q-1 en eski önce sıralanır, sayaç başlıkta', (t) async {
      await pump(t, const ModerationScreen(),
          role: UserRole.moderator, repo: FakeItemRepository(pending: [p1, p2]));
      expect(find.text('Moderasyon (2)'), findsOneWidget);
      final eski = t.getTopLeft(find.text('Eski ilan')).dy;
      final yeni = t.getTopLeft(find.text('Yeni ilan')).dy;
      expect(eski, lessThan(yeni));
    });

    testWidgets('Q-2 boş kuyruk', (t) async {
      await pump(t, const ModerationScreen(), role: UserRole.admin);
      expect(find.text('Onay bekleyen ilan yok.'), findsOneWidget);
    });

    testWidgets('Q-3 normal kullanıcı erişemez', (t) async {
      await pump(t, const ModerationScreen(),
          role: UserRole.user, repo: FakeItemRepository(pending: [p1]));
      expect(find.text('Bu sayfaya erişim izniniz yok.'), findsOneWidget);
      expect(find.text('Yeni ilan'), findsNothing);
    });

    testWidgets('Q-4 karta dokununca detay (onayla/reddet görünür)', (t) async {
      await pump(t, const ModerationScreen(),
          role: UserRole.moderator, repo: FakeItemRepository(pending: [p1]));
      await t.tap(find.text('Yeni ilan'));
      await t.pumpAndSettle();
      expect(find.text('Onayla'), findsOneWidget);
      expect(find.text('Reddet'), findsOneWidget);
    });
  });

  group('StatusChip', () {
    testWidgets('C-1 her durumun etiketi görünür', (t) async {
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: Column(children: [
        for (final s in ItemStatus.values) StatusChip(s),
      ]))));
      for (final s in ItemStatus.values) {
        expect(find.text(s.label), findsOneWidget, reason: s.name);
      }
    });

    testWidgets('C-2 expired bayrağı etiketi değiştirir', (t) async {
      await t.pumpWidget(MaterialApp(
          home: Scaffold(body: StatusChip(ItemStatus.active, expired: true))));
      expect(find.text('Süresi doldu'), findsOneWidget);
    });
  });

  group('Ana sayfa "İlanlarım" kartı', () {
    for (final r in UserRole.values) {
      testWidgets('N-1 ${r.name}', (t) async {
        await t.pumpWidget(wrapAll(DashboardScreen(onOpenTab: (_) {}), as(r)));
        await t.pumpAndSettle();
        final shown = r != UserRole.viewer;
        expect(find.text('İlanlarım', skipOffstage: false),
            shown ? findsOneWidget : findsNothing);
      });
    }

    testWidgets('N-2 kart İlanlarım ekranını açar', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
      await t.pumpWidget(wrapAll(DashboardScreen(onOpenTab: (_) {}), as(UserRole.user)));
      await t.pumpAndSettle();
      await t.tap(find.text('İlanlarım'));
      await t.pumpAndSettle();
      expect(find.byType(MyItemsScreen), findsOneWidget);
    });
  });
}

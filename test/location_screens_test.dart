import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/core/geo.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/models/claim_models.dart';
import 'package:mobil_ders_projesi/models/item.dart';
import 'package:mobil_ders_projesi/models/live_location.dart';
import 'package:mobil_ders_projesi/models/reference_models.dart';
import 'package:mobil_ders_projesi/providers/claims_provider.dart';
import 'package:mobil_ders_projesi/providers/items_provider.dart';
import 'package:mobil_ders_projesi/providers/live_share_provider.dart';
import 'package:mobil_ders_projesi/providers/location_provider.dart';
import 'package:mobil_ders_projesi/providers/reference_provider.dart';
import 'package:mobil_ders_projesi/screens/claims/handover_screen.dart';
import 'package:mobil_ders_projesi/screens/items/item_detail_screen.dart';
import 'package:mobil_ders_projesi/screens/items/item_form_screen.dart';
import 'package:mobil_ders_projesi/screens/items/items_screen.dart';
import 'package:mobil_ders_projesi/services/location_service.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/fake_claim_repositories.dart';
import 'helpers/fake_item_repository.dart';
import 'helpers/fake_location.dart';
import 'helpers/fake_reference_repository.dart';
import 'helpers/pump_app.dart';

FakeAuthProvider user([String uid = 'u1']) =>
    FakeAuthProvider()..profile = testUser(role: UserRole.user, uid: uid);

ReferenceProvider refs() => ReferenceProvider(FakeReferenceRepository(
      categories: const [
        ItemCategory(id: 'cuzdan', name: 'Cüzdan', icon: 'wallet', order: 1, isActive: true),
      ],
      districts: const [District(id: 'kale', name: 'Kale', isActive: true)],
    ))
  ..start();

void big(WidgetTester t) {
  t.view.physicalSize = const Size(800, 3000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

void main() {
  group('İlan formu konum bölümü', () {
    Future<(FakeItemRepository, FakeLocationService)> pumpForm(
      WidgetTester t, {
      FakeLocationService? svc,
      Item? existing,
    }) async {
      big(t);
      final s = svc ?? FakeLocationService();
      final repo = FakeItemRepository();
      final items = ItemsProvider(repo)..start('u1', isStaff: false);
      await t.pumpWidget(wrapAll(
        ItemFormScreen(existing: existing),
        user(),
        ref: refs(),
        items: items,
        location: LocationProvider(s),
      ));
      await t.pumpAndSettle();
      return (repo, s);
    }

    testWidgets('LF-1 konum yokken düğme; ekleyince yuvarlanmış özet ve Kaldır', (t) async {
      await pumpForm(t, svc: FakeLocationService(fix: const GeoFix(GeoPos(38.35549, 38.30951), 9)));
      expect(find.text('Konumumu kullan'), findsOneWidget);
      await t.tap(find.text('Konumumu kullan'));
      await t.pumpAndSettle();
      expect(find.text('Yaklaşık konum eklendi: 38.355, 38.310'), findsOneWidget);
      expect(find.text('Kaldır'), findsOneWidget);
      await t.tap(find.text('Kaldır'));
      await t.pumpAndSettle();
      expect(find.text('Konumumu kullan'), findsOneWidget);
    });

    testWidgets('LF-2 izin reddi: mesaj; kalıcı redde "Ayarlar\'ı aç"', (t) async {
      final (_, svc) = await pumpForm(t, svc: FakeLocationService(failure: LocationFailure.denied));
      await t.tap(find.text('Konumumu kullan'));
      await t.pumpAndSettle();
      expect(find.text('Konum izni verilmedi.'), findsOneWidget);
      expect(find.text("Ayarlar'ı aç"), findsNothing);
      expect(find.text('Konumumu kullan'), findsOneWidget);

      svc.failure = LocationFailure.deniedForever;
      await t.tap(find.text('Konumumu kullan'));
      await t.pumpAndSettle();
      expect(find.text('Konum izni kapalı. Ayarlardan izin verin.'), findsOneWidget);
      await t.tap(find.text("Ayarlar'ı aç"));
      expect(svc.settingsOpened, 1);
    });

    testWidgets('LF-3 gönderim: taslağa yuvarlanmış konum yazılır', (t) async {
      final (repo, _) = await pumpForm(
          t, svc: FakeLocationService(fix: const GeoFix(GeoPos(38.35549, 38.30951), 9)));
      await t.tap(find.text('Konumumu kullan'));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(DropdownButtonFormField<String>, 'Kategori'));
      await t.pumpAndSettle();
      await t.tap(find.text('Cüzdan').last);
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(DropdownButtonFormField<String>, 'İlçe'));
      await t.pumpAndSettle();
      await t.tap(find.text('Kale').last);
      await t.pumpAndSettle();
      await t.enterText(find.widgetWithText(TextFormField, 'Başlık'), 'Siyah cüzdan');
      await t.enterText(find.widgetWithText(TextFormField, 'Açıklama'), 'Siyah deri cüzdan, içinde kartlar var.');
      await t.tap(find.text('Onaya gönder'));
      await t.pumpAndSettle();
      expect(repo.created.single.$1.location, const GeoPos(38.355, 38.31));
    });

    testWidgets('LF-4 konum zorunlu değil; bulunanda uyarı, kayıpta yok', (t) async {
      final (repo, _) = await pumpForm(t);
      expect(find.textContaining('evinizin/iş yerinizin'), findsNothing);
      await t.tap(find.text('Buldum'));
      await t.pumpAndSettle();
      expect(find.textContaining('evinizin/iş yerinizin'), findsOneWidget);
      expect(repo.created, isEmpty);
    });

    testWidgets('LF-5 düzenlemede mevcut konum gösterilir ve kaldırılabilir', (t) async {
      final existing = testItem(location: const GeoPos(38.355, 38.309));
      await pumpForm(t, existing: existing);
      expect(find.text('Yaklaşık konum eklendi: 38.355, 38.309'), findsOneWidget);
    });
  });

  group('İlan detayı konum', () {
    Future<FakeLocationService> pumpDetail(
      WidgetTester t, {
      GeoPos? loc,
      FakeLocationService? svc,
    }) async {
      big(t);
      final s = svc ?? FakeLocationService(fix: const GeoFix(GeoPos(38.3552, 38.3095), 10));
      final items = ItemsProvider(FakeItemRepository(active: [
        testItem(id: 'i1', type: ItemType.found, location: loc),
      ]))
        ..start('u9', isStaff: false);
      await t.pumpWidget(wrapAll(const ItemDetailScreen(itemId: 'i1'), user('u9'),
          ref: refs(), items: items, location: LocationProvider(s)));
      await t.pumpAndSettle();
      return s;
    }

    testWidgets('LD-1 konumsuz ilanda konum bloğu yok', (t) async {
      await pumpDetail(t);
      expect(find.text('Haritada aç'), findsNothing);
    });

    testWidgets('LD-2 konum, "Haritada aç" ve "Uzaklığımı göster"', (t) async {
      final s = await pumpDetail(t, loc: const GeoPos(38.356, 38.3095));
      expect(find.textContaining('38.356, 38.309'), findsOneWidget);
      expect(find.textContaining('Size'), findsNothing); // otomatik konum alınmaz
      expect(s.currentCalls, 0);
      await t.tap(find.text('Haritada aç'));
      await t.pumpAndSettle();
      expect(s.opened.single, const GeoPos(38.356, 38.3095));
      await t.tap(find.text('Uzaklığımı göster'));
      await t.pumpAndSettle();
      expect(find.textContaining(' · Size '), findsOneWidget);
      expect(find.text('Uzaklığımı göster'), findsNothing);
    });

    testWidgets('LD-3 harita açılamazsa bilgi mesajı', (t) async {
      final s = await pumpDetail(t, loc: const GeoPos(38.356, 38.3095));
      s.mapsOk = false;
      await t.tap(find.text('Haritada aç'));
      await t.pumpAndSettle();
      expect(find.text('Harita açılamadı.'), findsOneWidget);
    });

    testWidgets('LD-4 uzaklık için konum reddedilirse mesaj', (t) async {
      await pumpDetail(t,
          loc: const GeoPos(38.356, 38.3095),
          svc: FakeLocationService(failure: LocationFailure.serviceDisabled));
      await t.tap(find.text('Uzaklığımı göster'));
      await t.pumpAndSettle();
      expect(find.text('Konum servisi kapalı. Cihaz ayarlarından açın.'), findsOneWidget);
    });
  });

  group('İlanlar listesi: Yakınlık', () {
    Future<FakeLocationService> pumpList(WidgetTester t, FakeLocationService s) async {
      big(t);
      final items = ItemsProvider(FakeItemRepository(active: [
        testItem(id: 'a', title: 'Uzak cüzdan', location: const GeoPos(38.50, 38.31)),
        testItem(id: 'b', title: 'Konumsuz cüzdan'),
        testItem(id: 'c', title: 'Yakın cüzdan', location: const GeoPos(38.3555, 38.3095)),
      ]))
        ..start('u1', isStaff: false);
      await t.pumpWidget(wrapAll(const ItemsScreen(), user(),
          ref: refs(), items: items, location: LocationProvider(s)));
      await t.pumpAndSettle();
      return s;
    }

    double top(WidgetTester t, String text) => t.getTopLeft(find.text(text)).dy;

    testWidgets('LY-1 Yakınlık açılınca yakından uzağa, konumsuz sonda; kapanınca eski sıra', (t) async {
      await pumpList(t, FakeLocationService(fix: const GeoFix(GeoPos(38.3552, 38.3095), 10)));
      expect(top(t, 'Uzak cüzdan'), lessThan(top(t, 'Yakın cüzdan'))); // varsayılan sıra
      await t.tap(find.text('Yakınlık'));
      await t.pumpAndSettle();
      expect(top(t, 'Yakın cüzdan'), lessThan(top(t, 'Uzak cüzdan')));
      expect(top(t, 'Uzak cüzdan'), lessThan(top(t, 'Konumsuz cüzdan')));
      expect(find.textContaining('uzaklıkta'), findsNWidgets(2));
      await t.tap(find.text('Yakınlık'));
      await t.pumpAndSettle();
      expect(find.textContaining('uzaklıkta'), findsNothing);
      expect(top(t, 'Uzak cüzdan'), lessThan(top(t, 'Yakın cüzdan')));
    });

    testWidgets('LY-2 konum alınamazsa çip kapanır ve mesaj verilir', (t) async {
      await pumpList(t, FakeLocationService(failure: LocationFailure.denied));
      await t.tap(find.text('Yakınlık'));
      await t.pumpAndSettle();
      expect(find.text('Konum izni verilmedi.'), findsOneWidget);
      expect(t.widget<FilterChip>(find.byType(FilterChip)).selected, isFalse);
      expect(find.textContaining('uzaklıkta'), findsNothing);
    });
  });

  group('Teslim: canlı konum kartı', () {
    Future<(FakeLiveLocationRepository, FakeLocationService, LiveShareProvider)> pumpHandover(
      WidgetTester t, {
      HandoverStatus status = HandoverStatus.scheduled,
      String uid = 'u1',
    }) async {
      big(t);
      final svc = FakeLocationService(fix: const GeoFix(GeoPos(38.3552, 38.3095), 10));
      final repo = FakeLiveLocationRepository();
      final live = LiveShareProvider(repo, svc);
      final claims = ClaimsProvider(FakeClaimRepository(), FakeMatchRepository(),
          FakeHandoverRepository(mine: [
            testHandover(
                status: status,
                method: HandoverMethod.direct,
                scheduledAt: DateTime.now().add(const Duration(days: 1)),
                directApproved: true),
          ]))
        ..start(uid, isStaff: false);
      await t.pumpWidget(wrapAll(const HandoverScreen(handoverId: 'i1_u2'), user(uid),
          ref: refs(), claims: claims, location: LocationProvider(svc), live: live));
      await t.pumpAndSettle();
      return (repo, svc, live);
    }

    testWidgets('LH-1 planlanmamış teslimde kart yok', (t) async {
      await pumpHandover(t, status: HandoverStatus.planning);
      expect(find.text('Canlı konum'), findsNothing);
    });

    testWidgets('LH-2 planlı teslim: rıza penceresi, Vazgeç yazmaz, Paylaş başlatır, Durdur siler', (t) async {
      final (repo, svc, live) = await pumpHandover(t);
      expect(find.text('Canlı konum'), findsOneWidget);
      expect(find.text('Karşı taraf konum paylaşmıyor.'), findsOneWidget);
      await t.tap(find.text('Konumumu paylaş (60 dk)'));
      await t.pumpAndSettle();
      expect(find.textContaining('en çok 60 dakika'), findsOneWidget);
      await t.tap(find.text('Vazgeç'));
      await t.pumpAndSettle();
      expect(repo.started, isEmpty);
      expect(svc.currentCalls, 0);

      await t.tap(find.text('Konumumu paylaş (60 dk)'));
      await t.pumpAndSettle();
      await t.tap(find.text('Paylaş'));
      await t.pumpAndSettle();
      expect(repo.started.length, 1);
      expect(find.textContaining('Paylaşılıyor · kalan'), findsOneWidget);
      await t.tap(find.text('Durdur'));
      await t.pumpAndSettle();
      expect(repo.stopped.length, 1);
      expect(find.text('Konumumu paylaş (60 dk)'), findsOneWidget);
      expect(live.sharing, isFalse);
    });

    testWidgets('LH-3 karşı taraf konumu: mesafe, harita; eski konum etiketi', (t) async {
      final (repo, svc, live) = await pumpHandover(t);
      live.myFix = const GeoFix(GeoPos(38.3552, 38.3095), 10);
      final now = DateTime.now();
      repo.emitPeer(LiveLocation(
          uid: 'u2',
          pos: const GeoPos(38.3562, 38.3095),
          accuracy: 6,
          startedAt: now,
          expiresAt: now.add(const Duration(minutes: 50)),
          updatedAt: now));
      await t.pumpAndSettle();
      expect(find.textContaining('Karşı tarafın konumu · az önce'), findsOneWidget);
      expect(find.textContaining('Size yaklaşık'), findsOneWidget);
      expect(find.text('Konum güncel değil'), findsNothing);
      await t.tap(find.text('Haritada aç'));
      expect(svc.opened.single, const GeoPos(38.3562, 38.3095));

      repo.emitPeer(LiveLocation(
          uid: 'u2',
          pos: const GeoPos(38.3562, 38.3095),
          accuracy: 6,
          startedAt: now.subtract(const Duration(minutes: 10)),
          expiresAt: now.add(const Duration(minutes: 50)),
          updatedAt: now.subtract(const Duration(minutes: 5))));
      await t.pumpAndSettle();
      expect(find.text('Konum güncel değil'), findsOneWidget);
      expect(find.textContaining('5 dk önce'), findsOneWidget);
    });

    testWidgets('LH-4 uygulama arka plana gidince paylaşım durur', (t) async {
      final (repo, _, live) = await pumpHandover(t);
      await t.tap(find.text('Konumumu paylaş (60 dk)'));
      await t.pumpAndSettle();
      await t.tap(find.text('Paylaş'));
      await t.pumpAndSettle();
      expect(live.sharing, isTrue);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await t.pumpAndSettle();
      expect(live.sharing, isFalse);
      expect(repo.stopped.length, 1);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });

    testWidgets('LH-5 konum izni reddedilirse hata görünür, paylaşım başlamaz', (t) async {
      final (repo, svc, live) = await pumpHandover(t);
      svc.failure = LocationFailure.denied;
      await t.tap(find.text('Konumumu paylaş (60 dk)'));
      await t.pumpAndSettle();
      await t.tap(find.text('Paylaş'));
      await t.pumpAndSettle();
      expect(find.text('Konum izni verilmedi.'), findsOneWidget);
      expect(live.sharing, isFalse);
      expect(repo.started, isEmpty);
    });
  });
}

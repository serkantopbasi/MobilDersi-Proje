import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/screens/items/items_screen.dart';
import 'package:mobil_ders_projesi/main.dart' show AuthGate;
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/models/item.dart';
import 'package:mobil_ders_projesi/providers/auth_provider.dart';
import 'package:mobil_ders_projesi/providers/items_provider.dart';
import 'package:mobil_ders_projesi/screens/auth/login_screen.dart';
import 'package:mobil_ders_projesi/screens/auth/register_screen.dart';
import 'package:mobil_ders_projesi/screens/home/dashboard_screen.dart';
import 'package:mobil_ders_projesi/screens/items/item_detail_screen.dart';
import 'package:mobil_ders_projesi/services/auth_service.dart';

import 'package:mobil_ders_projesi/widgets/floating_nav_bar.dart';
import 'helpers/fake_auth_provider.dart';
import 'helpers/fake_item_repository.dart';
import 'helpers/pump_app.dart';

class _Svc implements AuthService {
  @override
  Stream<User?> authStateChanges() => const Stream.empty();
  @override
  dynamic noSuchMethod(Invocation i) => Future<void>.value();
  @override
  Stream<AppUser?> watchProfile(String uid) => const Stream.empty();
}

class _FakeUser implements User {
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

FakeAuthProvider _guest() => FakeAuthProvider()..isGuest = true;

void main() {
  test(
    'G-1 AuthProvider.isGuest: başlatma sürerken false, oturum yoksa true',
    () async {
      final p = AuthProvider(_Svc());
      expect(p.initializing, isTrue);
      expect(p.isGuest, isFalse);
      p.initializing = false;
      expect(p.isGuest, isTrue);
      p.dispose();
    },
  );

  testWidgets(
    'G-2 AuthGate: oturum yok → LoginScreen DEĞİL, misafir kabuğu (alt çubuk yok)',
    (t) async {
      await t.pumpWidget(wrapAll(const AuthGate(), _guest()));
      await t.pumpAndSettle();
      expect(find.byType(LoginScreen), findsNothing);
      expect(find.byType(DashboardScreen), findsOneWidget);
      expect(find.byType(FloatingNavItem), findsNothing);
      expect(find.byType(FloatingNavBar), findsNothing);
      expect(find.text('Profil'), findsNothing);
      expect(find.text('Hoş geldin'), findsOneWidget);
      expect(find.text('Misafir'), findsOneWidget);
    },
  );

  testWidgets('G-2b AuthGate: oturumlu user → 5 sekme', (t) async {
    final a = FakeAuthProvider()..profile = testUser(role: UserRole.user);
    await t.pumpWidget(wrapAll(const AuthGate(), a));
    await t.pumpAndSettle();
    expect(find.byType(FloatingNavItem), findsNWidgets(5));
  });

  testWidgets(
    'G-3 misafir ana sayfa: viewer kartları; ikon alt sayfasından Giriş yap açar, geri dönülür; Kayıt ol açar',
    (t) async {
      t.view.physicalSize = const Size(800, 3000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(wrapAll(DashboardScreen(onOpenTab: (_) {}), _guest()));
      await t.pumpAndSettle();
      expect(find.text('İlanlara göz at'), findsOneWidget);
      expect(find.text('Teslim noktaları'), findsOneWidget);
      expect(find.text('Taleplerim'), findsNothing);
      await t.tap(find.byTooltip('Giriş yap veya kayıt ol'));
      await t.pumpAndSettle();
      expect(find.text('Aramıza katıl'), findsOneWidget);
      await t.tap(find.text('Giriş yap'));
      await t.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      await t.tap(find.byTooltip('Geri'));
      await t.pumpAndSettle();
      expect(find.byType(LoginScreen), findsNothing);
      await t.tap(find.byTooltip('Giriş yap veya kayıt ol'));
      await t.pumpAndSettle();
      await t.tap(find.text('Kayıt ol'));
      await t.pumpAndSettle();
      expect(find.byType(RegisterScreen), findsOneWidget);
    },
  );

  test(
    'G-4 arama/filtre: "Yeniden dene" korur, oturum değişimi (stop) sıfırlar',
    () async {
      final p = ItemsProvider(FakeItemRepository())
        ..start('u1', isStaff: false);
      p.setQuery('cüzdan');
      p.setFilters(category: 'telefon', district: 'kale');
      p.restart();
      expect(p.query, 'cüzdan');
      expect(p.categoryId, 'telefon');
      expect(p.districtId, 'kale');
      p.stop(); // çıkış / kullanıcı değişimi
      expect(p.query, '');
      expect(p.activeFilterCount, 0);
      p.startGuest();
      p.setQuery('x');
      p.restart();
      expect(p.query, 'x'); // misafirde de korunur
      p.dispose();
    },
  );

  test(
    'G-5 ItemsProvider.startGuest: yalnız active akışı, mine boş, restart çalışır',
    () async {
      final repo = FakeItemRepository(
        active: [testItem(id: 'a1')],
        mine: [testItem(id: 'm1')],
      );
      final p = ItemsProvider(repo)..startGuest();
      await Future<void>.delayed(Duration.zero);
      expect(p.loading, isFalse);
      expect(p.activeItems.map((i) => i.id), ['a1']);
      expect(p.myItems, isEmpty);
      p.restart();
      await Future<void>.delayed(Duration.zero);
      expect(p.activeItems.length, 1);
      // girişe geçiş: mine akışı açılır
      p.start('u1', isStaff: false);
      await Future<void>.delayed(Duration.zero);
      expect(p.myItems.map((i) => i.id), ['m1']);
      p.dispose();
    },
  );

  testWidgets(
    'G-6 misafirde ClaimsScope akış açmaz, ItemsScope misafir akışını açar',
    (t) async {
      final items = ItemsProvider(
        FakeItemRepository(active: [testItem(id: 'a1')]),
      );
      await t.pumpWidget(wrapAll(const AuthGate(), _guest(), items: items));
      await t.pumpAndSettle();
      expect(items.activeItems.map((i) => i.id), ['a1']);
      expect(items.myItems, isEmpty);
    },
  );

  testWidgets(
    'G-7 ilan detayı misafirde: eylem yok, giriş daveti var, çökmez',
    (t) async {
      final items = ItemsProvider(
        FakeItemRepository(
          active: [
            testItem(id: 'i1', type: ItemType.found, title: 'Bulunan cüzdan'),
          ],
        ),
      )..startGuest();
      t.view.physicalSize = const Size(800, 3200);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        wrapAll(const ItemDetailScreen(itemId: 'i1'), _guest(), items: items),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.text('Bulunan cüzdan'), findsWidgets);
      expect(find.text('Bu benim'), findsNothing);
      expect(find.text('İlanı kapat'), findsNothing);
      expect(find.text('Giriş yap'), findsOneWidget);
    },
  );

  testWidgets(
    'G-8 girişe geçince açık giriş rotası kapanır, kabuk normal rolle görünür',
    (t) async {
      t.view.physicalSize = const Size(800, 2400);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final a = _guest();
      await t.pumpWidget(wrapAll(const AuthGate(), a));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Giriş yap veya kayıt ol'));
      await t.pumpAndSettle();
      await t.tap(find.text('Giriş yap'));
      await t.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      // oturum açıldı (sahte): profil + kullanıcı var
      a
        ..isGuest = false
        ..firebaseUser = _FakeUser()
        ..profile = testUser(role: UserRole.user)
        ..notifyListeners();
      await t.pumpAndSettle();
      expect(find.byType(LoginScreen), findsNothing);
      expect(find.byType(FloatingNavItem), findsNWidgets(5));
    },
  );

  testWidgets(
    'G-9 misafir: arama alanına dokununca İlanlar ayrı sayfa açılır, geri dönülür',
    (t) async {
      t.view.physicalSize = const Size(800, 3000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(wrapAll(const AuthGate(), _guest()));
      await t.pumpAndSettle();
      expect(find.byType(ItemsScreen), findsNothing);
      await t.tap(find.text('Kayıp ya da bulunan eşya ara…'));
      await t.pumpAndSettle();
      expect(find.byType(ItemsScreen), findsOneWidget);
      expect(
        find.byType(FloatingNavBar),
        findsNothing,
      ); // sayfada da alt çubuk yok
      await t.tap(find.byType(BackButton));
      await t.pumpAndSettle();
      expect(find.byType(ItemsScreen), findsNothing);
      expect(find.byType(DashboardScreen), findsOneWidget);
    },
  );

  testWidgets(
    'G-9b "İlanlara göz at" kartı ve "Tümünü gör" da İlanlar sayfasını açar',
    (t) async {
      t.view.physicalSize = const Size(800, 3000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(wrapAll(const AuthGate(), _guest()));
      await t.pumpAndSettle();
      await t.tap(find.text('İlanlara göz at'));
      await t.pumpAndSettle();
      expect(find.byType(ItemsScreen), findsOneWidget);
      await t.tap(find.byType(BackButton));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Tümünü gör'));
      await t.tap(find.text('Tümünü gör'));
      await t.pumpAndSettle();
      expect(find.byType(ItemsScreen), findsOneWidget);
    },
  );
}

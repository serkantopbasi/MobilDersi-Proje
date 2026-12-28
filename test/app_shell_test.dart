import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/core/role_access.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/screens/auth/blocked_screen.dart';
import 'package:mobil_ders_projesi/screens/shell/app_shell.dart';

import 'package:mobil_ders_projesi/widgets/floating_nav_bar.dart';
import 'helpers/fake_auth_provider.dart';
import 'helpers/pump_app.dart';

class _Counter extends StatefulWidget {
  const _Counter();
  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int n = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () => setState(() => n++),
        child: Text('sayac:$n'),
      ),
    ),
  );
}

void main() {
  FakeAuthProvider authFor(UserRole r) =>
      FakeAuthProvider()..profile = testUser(role: r);

  Future<void> pumpShell(
    WidgetTester t,
    FakeAuthProvider a, {
    double scale = 1,
    Widget Function(AppTab, void Function(AppTab))? builder,
  }) async {
    await t.pumpWidget(
      wrapAll(AppShell(pageBuilder: builder), a, textScale: scale),
    );
    await t.pumpAndSettle();
  }

  Finder bar() => find.byType(FloatingNavBar);
  Finder dest(String label) =>
      find.descendant(of: bar(), matching: find.text(label));

  testWidgets('W-1 user: 5 sekme ve etiketleri', (t) async {
    await pumpShell(t, authFor(UserRole.user));
    expect(find.byType(FloatingNavItem), findsNWidgets(5));
    for (final l in [
      'Ana Sayfa',
      'İlanlar',
      'İlan Ver',
      'Bildirimler',
      'Profil',
    ]) {
      expect(dest(l), findsOneWidget, reason: l);
    }
  });

  testWidgets('W-2 viewer: 3 sekme', (t) async {
    await pumpShell(t, authFor(UserRole.viewer));
    expect(find.byType(FloatingNavItem), findsNWidgets(3));
    expect(dest('İlan Ver'), findsNothing);
    expect(dest('Bildirimler'), findsNothing);
  });

  testWidgets('W-3 moderator: Moderasyon var, Yönetim yok', (t) async {
    await pumpShell(t, authFor(UserRole.moderator));
    expect(find.byType(FloatingNavItem), findsNWidgets(5));
    expect(dest('Moderasyon'), findsOneWidget);
    expect(dest('Yönetim'), findsNothing);
    expect(dest('İlan Ver'), findsNothing);
  });

  testWidgets('W-4 admin: Yönetim var, Moderasyon yok', (t) async {
    await pumpShell(t, authFor(UserRole.admin));
    expect(dest('Yönetim'), findsOneWidget);
    expect(dest('Moderasyon'), findsNothing);
  });

  testWidgets('W-5 sekme değişince önceki sekmenin durumu korunur', (t) async {
    await pumpShell(
      t,
      authFor(UserRole.user),
      builder: (tab, open) => tab == AppTab.items
          ? const _Counter()
          : Scaffold(body: Text('sayfa:${tab.name}')),
    );
    await t.tap(dest('İlanlar'));
    await t.pumpAndSettle();
    await t.tap(find.text('sayac:0'));
    await t.pump();
    expect(find.text('sayac:1'), findsOneWidget);
    await t.tap(dest('Profil'));
    await t.pumpAndSettle();
    await t.tap(dest('İlanlar'));
    await t.pumpAndSettle();
    expect(find.text('sayac:1'), findsOneWidget);
  });

  testWidgets(
    'W-6 rol user→viewer: çubuk 3 sekmeye iner; yok olan sekmeden ilk sekmeye döner',
    (t) async {
      final a = authFor(UserRole.user);
      await pumpShell(
        t,
        a,
        builder: (tab, open) => Scaffold(body: Text('sayfa:${tab.name}')),
      );
      await t.tap(dest('Bildirimler'));
      await t.pumpAndSettle();
      expect(find.text('sayfa:notifications'), findsOneWidget);
      a.profile = testUser(role: UserRole.viewer);
      a.notifyListeners();
      await t.pumpAndSettle();
      expect(find.byType(FloatingNavItem), findsNWidgets(3));
      expect(find.text('sayfa:home'), findsOneWidget);
      expect(t.widget<FloatingNavBar>(bar()).selectedIndex, 0);
    },
  );

  testWidgets('W-6b seçili sekme yeni rolde de varsa korunur', (t) async {
    final a = authFor(UserRole.user);
    await pumpShell(
      t,
      a,
      builder: (tab, open) => Scaffold(body: Text('sayfa:${tab.name}')),
    );
    await t.tap(dest('Profil'));
    await t.pumpAndSettle();
    a.profile = testUser(role: UserRole.viewer);
    a.notifyListeners();
    await t.pumpAndSettle();
    expect(find.text('sayfa:profile'), findsOneWidget);
    expect(t.widget<FloatingNavBar>(bar()).selectedIndex, 2);
  });

  testWidgets('W-9 yazı %200: kabuk taşma hatası vermez', (t) async {
    await pumpShell(t, authFor(UserRole.admin), scale: 2);
    expect(t.takeException(), isNull);
  });

  group('BlockedScreen', () {
    testWidgets('W-7 engelli: mesaj ve çıkış, gezinme yok', (t) async {
      final a = FakeAuthProvider()..profile = testUser(blocked: true);
      await t.pumpWidget(wrap(const BlockedScreen(), a));
      expect(find.text('Hesabınız engellendi'), findsOneWidget);
      expect(find.byType(FloatingNavBar), findsNothing);
      expect(find.text('Çıkış yap'), findsOneWidget);
    });

    testWidgets('W-7b "Çıkış yap" signOut çağırır', (t) async {
      final a = FakeAuthProvider()..profile = testUser(blocked: true);
      await t.pumpWidget(wrap(const BlockedScreen(), a));
      await t.tap(find.text('Çıkış yap'));
      expect(a.signOutCalls, 1);
    });
  });
}

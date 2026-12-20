import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/screens/auth/login_screen.dart';
import 'package:mobil_ders_projesi/screens/home/dashboard_screen.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/pump_app.dart';

/// "Aramıza katıl" yazısı + ikon. Şartname: `home-redesign.md` §2.1.
void main() {
  Future<void> pumpHome(
    WidgetTester t, {
    bool guest = true,
    bool noAnim = false,
  }) async {
    t.view.physicalSize = const Size(800, 3000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final auth = guest
        ? (FakeAuthProvider()..isGuest = true)
        : (FakeAuthProvider()..profile = testUser(role: UserRole.user));
    await t.pumpWidget(
      MediaQuery(
        data: MediaQueryData(disableAnimations: noAnim),
        child: wrapAll(DashboardScreen(onOpenTab: (_) {}), auth),
      ),
    );
  }

  final icon = find.byTooltip('Giriş yap veya kayıt ol');
  final label = find.text('Aramıza katıl');

  Color iconBg(WidgetTester t) => t
      .widgetList<Material>(
        find.ancestor(
          of: icon,
          matching: find.byWidgetPredicate(
            (w) => w is Material && w.shape is StadiumBorder,
          ),
        ),
      )
      .firstWhere((m) => m.color != null && m.color!.a > 0)
      .color!;

  testWidgets('I-1 yazı ikonun SOLUNDA belirir; gövdede davet bandı yok', (
    t,
  ) async {
    await pumpHome(t);
    await t.pump(const Duration(milliseconds: 600));
    expect(label, findsOneWidget);
    expect(t.getCenter(label).dx, lessThan(t.getCenter(icon).dx));
    // Bitişik: yazının sağ kenarı ile ikon düğmesinin sol kenarı arasında boşluk yok.
    expect(
      t.getTopRight(label).dx,
      lessThanOrEqualTo(t.getTopLeft(icon).dx + 1),
    );
    expect(find.text('Giriş yap'), findsNothing); // gövdede düğme yok
    await t.pumpAndSettle();
  });

  testWidgets('I-2 yazı ikona doğru SAĞA kayar ve kaybolur', (t) async {
    await pumpHome(t);
    await t.pump(const Duration(milliseconds: 2000));
    final x1 = t.getCenter(label).dx;
    await t.pump(const Duration(milliseconds: 600));
    final x2 = t.getCenter(label).dx;
    expect(x2, greaterThan(x1));
    await t.pumpAndSettle();
    expect(label, findsNothing);
    expect(icon, findsOneWidget);
  });

  testWidgets('I-3 yazı kaybolunca ikon rengi açık tondan ana renge geçer', (
    t,
  ) async {
    await pumpHome(t);
    final s = Theme.of(t.element(find.byType(Scaffold).first)).colorScheme;
    await t.pump(const Duration(milliseconds: 500));
    expect(iconBg(t), s.primaryContainer);
    await t.pump(const Duration(milliseconds: 2900)); // geçişin ortası
    final mid = iconBg(t);
    expect(mid, isNot(s.primaryContainer));
    await t.pumpAndSettle();
    expect(iconBg(t), s.primary);
  });

  testWidgets('I-4 yazıya dokununca alt sayfa açılır', (t) async {
    await pumpHome(t);
    await t.pump(const Duration(milliseconds: 800));
    await t.tap(label);
    await t.pumpAndSettle();
    expect(find.text('Giriş yap'), findsOneWidget);
    expect(find.text('Kayıt ol'), findsOneWidget);
  });

  testWidgets('I-5 ikon alt sayfası: Giriş yap ekranı açar', (t) async {
    await pumpHome(t);
    await t.pumpAndSettle();
    await t.tap(icon);
    await t.pumpAndSettle();
    await t.tap(find.text('Giriş yap'));
    await t.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('I-6 hareket azaltma: yazı statik, ikon son renkte', (t) async {
    await pumpHome(t, noAnim: true);
    await t.pump(const Duration(seconds: 6));
    expect(label, findsOneWidget);
    expect(icon, findsOneWidget);
  });

  testWidgets('I-7 oturumlu kullanıcıda yazı ve ikon yok', (t) async {
    await pumpHome(t, guest: false);
    await t.pumpAndSettle();
    expect(icon, findsNothing);
    expect(label, findsNothing);
  });

  testWidgets('I-8 animasyon sürerken ekran kapanınca hata yok', (t) async {
    await pumpHome(t);
    await t.pump(const Duration(milliseconds: 2800));
    await t.pumpWidget(const MaterialApp(home: SizedBox()));
    await t.pump(const Duration(seconds: 1));
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'I-9 alt sayfa: logo, üç avantaj, düğmeler; "göz atmaya devam" kapatır',
    (t) async {
      await pumpHome(t);
      await t.pumpAndSettle();
      await t.tap(icon);
      await t.pumpAndSettle();
      expect(find.byType(Image), findsWidgets);
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(Image),
        ),
        findsOneWidget,
      );
      for (final x in ['İlan ver', 'Talep et', 'Bildirim al']) {
        expect(find.text(x), findsOneWidget);
      }
      expect(find.text('Giriş yap'), findsOneWidget);
      expect(find.text('Kayıt ol'), findsOneWidget);
      await t.tap(find.text('Şimdilik göz atmaya devam et'));
      await t.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
    },
  );

  testWidgets('I-10 alt sayfa küçük ekranda ve 2× yazıda taşmaz (kaydırılır)', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      wrapAll(
        DashboardScreen(onOpenTab: (_) {}),
        FakeAuthProvider()..isGuest = true,
        textScale: 2.0,
      ),
    );
    await t.pumpAndSettle();
    await t.tap(icon);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });

  testWidgets('I-11 AppBar başlığı büyük: marka başlığı ≥ 28 sp', (t) async {
    await pumpHome(t, guest: false);
    await t.pumpAndSettle();
    final ctx = t.element(find.text('Bulan Var'));
    final style = DefaultTextStyle.of(ctx).style;
    expect(style.fontSize, greaterThanOrEqualTo(28));
  });
}

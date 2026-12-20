import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/core/app_theme.dart';
import 'package:mobil_ders_projesi/screens/auth/login_screen.dart';
import 'package:mobil_ders_projesi/screens/splash/splash_screen.dart';
import 'package:mobil_ders_projesi/widgets/brand_scaffold.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/pump_app.dart';

void main() {
  testWidgets('BS-1 beyaz zemin ve sol üstte çeyrek daire süsü', (t) async {
    await t.pumpWidget(const MaterialApp(
        home: BrandScaffold(body: Center(child: Text('içerik')))));
    expect(t.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
        const Color(0xFFFFFFFF));
    final quarter = find.descendant(
        of: find.byType(IgnorePointer), matching: find.byType(Container));
    expect(quarter, findsOneWidget); // tek çeyrek daire, tek renk
    expect(t.getTopLeft(quarter), Offset.zero);
    expect(t.widget<Container>(quarter).decoration, isA<BoxDecoration>());
    expect(find.text('içerik'), findsOneWidget);
  });

  testWidgets('BS-2 süs dokunmayı engellemez', (t) async {
    var taps = 0;
    await t.pumpWidget(MaterialApp(
        home: BrandScaffold(
            body: Align(
                alignment: Alignment.topLeft,
                child: TextButton(onPressed: () => taps++, child: const Text('Dokun'))))));
    await t.tap(find.text('Dokun'));
    expect(taps, 1);
  });

  testWidgets('BS-3 giriş ve açılış ekranı aynı zemini kullanır', (t) async {
    await t.pumpWidget(wrap(const LoginScreen(), FakeAuthProvider()));
    expect(find.byType(BrandScaffold), findsOneWidget);
    await t.pumpWidget(MaterialApp(home: SplashScreen(onFinished: () {})));
    expect(find.byType(BrandScaffold), findsOneWidget);
    await t.pumpAndSettle(const Duration(seconds: 3));
  });

  testWidgets('BS-4 uygulama içi sayfa da beyaz zemin + süs taşır, geçişte opak', (t) async {
    await t.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: Builder(
          builder: (c) => Scaffold(
                body: TextButton(
                    onPressed: () => Navigator.of(c).push(MaterialPageRoute<void>(
                        builder: (_) => const Scaffold(body: Text('ikinci')))),
                    child: const Text('git')),
              )),
    ));
    expect(find.byType(BrandBackground), findsOneWidget);
    await t.tap(find.text('git'));
    await t.pumpAndSettle();
    // Her rota kendi süslü zeminini taşır.
    expect(find.byType(BrandBackground, skipOffstage: false), findsNWidgets(2));
    expect(find.text('ikinci'), findsOneWidget);
    expect(AppTheme.light().scaffoldBackgroundColor, Colors.transparent);
  });
}

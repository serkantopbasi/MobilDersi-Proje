import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/main.dart';
import 'package:mobil_ders_projesi/screens/splash/splash_screen.dart';

Widget _app(Widget home,
        {Brightness brightness = Brightness.light, double scale = 1, bool noAnim = false}) =>
    MediaQuery(
      data: MediaQueryData(
          platformBrightness: brightness,
          textScaler: TextScaler.linear(scale),
          disableAnimations: noAnim),
      child: MaterialApp(home: home),
    );

void main() {
  testWidgets('SP-1 ad logonun üstünde, çubuk altta, zemin beyaz', (t) async {
    await t.pumpWidget(_app(SplashScreen(onFinished: () {})));
    final name = t.getTopLeft(find.text('Bulan Var')).dy;
    final logo = t.getTopLeft(find.byType(Image)).dy;
    final bar = t.getTopLeft(find.byType(LinearProgressIndicator)).dy;
    expect(name < logo && logo < bar, isTrue);
    expect(t.widget<Text>(find.text('Bulan Var')).style?.fontSize, 45);
    expect(t.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
        const Color(0xFFFFFFFF));
    await t.pumpAndSettle(const Duration(seconds: 3));
  });

  testWidgets('SP-2 çubuk 0→1 dolar, onFinished bir kez', (t) async {
    var n = 0;
    await t.pumpWidget(_app(SplashScreen(onFinished: () => n++)));
    double v() =>
        t.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value!;
    expect(v(), 0);
    await t.pump(const Duration(seconds: 1));
    expect(v(), inExclusiveRange(0, 1));
    expect(n, 0);
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(milliseconds: 50));
    expect(v(), 1);
    expect(n, 1);
    await t.pump(const Duration(seconds: 2));
    expect(n, 1);
  });

  testWidgets('SP-3 StartupGate: önce splash, sonra ana ekran', (t) async {
    await t.pumpWidget(_app(StartupGate(homeBuilder: (_) => const Text('ANA'))));
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('ANA'), findsNothing);
    await t.pump(const Duration(seconds: 2));
    await t.pumpAndSettle();
    expect(find.text('ANA'), findsOneWidget);
    expect(find.byType(SplashScreen), findsNothing);
  });

  testWidgets('SP-4 koyu sistem temasında da beyaz', (t) async {
    await t.pumpWidget(
        _app(SplashScreen(onFinished: () {}), brightness: Brightness.dark));
    expect(t.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
        const Color(0xFFFFFFFF));
    await t.pumpAndSettle(const Duration(seconds: 3));
  });

  for (final (size, scale) in [
    (const Size(320, 568), 1.0),
    (const Size(640, 360), 1.0),
    (const Size(360, 640), 2.0),
  ]) {
    testWidgets('SP-5 $size ölçek $scale: taşma yok', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(SplashScreen(onFinished: () {}), scale: scale));
      expect(t.takeException(), isNull);
      final name = t.getRect(find.text('Bulan Var'));
      expect(name.left >= 0 && name.right <= size.width, isTrue);
      await t.pumpAndSettle(const Duration(seconds: 3));
    });
  }

  testWidgets('SP-6 hareket azaltma: süre kısalır', (t) async {
    var n = 0;
    await t.pumpWidget(_app(SplashScreen(onFinished: () => n++), noAnim: true));
    await t.pump(const Duration(milliseconds: 700));
    expect(n, 1);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/core/app_theme.dart';
import 'package:mobil_ders_projesi/core/role_access.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/screens/shell/app_shell.dart';
import 'package:mobil_ders_projesi/widgets/fade_slide_in.dart';
import 'package:mobil_ders_projesi/widgets/floating_nav_bar.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/pump_app.dart';

Widget _host(Widget child, {bool noAnim = false}) => MaterialApp(
  theme: AppTheme.light(),
  builder: (c, w) => MediaQuery(
    data: MediaQuery.of(c).copyWith(disableAnimations: noAnim),
    child: w!,
  ),
  home: Scaffold(body: child),
);

double _opacity(WidgetTester t) => t
    .widget<Opacity>(
      find.descendant(
        of: find.byType(FadeSlideIn),
        matching: find.byType(Opacity),
      ),
    )
    .opacity;

void main() {
  testWidgets('M-1 FadeSlideIn: 0 → 1, çocuk hep ağaçta ve dokunulabilir', (
    t,
  ) async {
    var taps = 0;
    await t.pumpWidget(
      _host(
        FadeSlideIn(
          child: TextButton(onPressed: () => taps++, child: const Text('x')),
        ),
      ),
    );
    expect(_opacity(t), 0);
    expect(find.text('x'), findsOneWidget);
    await t.tap(find.text('x'));
    expect(taps, 1);
    await t.pump(AppMotion.normal + const Duration(milliseconds: 10));
    expect(_opacity(t), 1);
  });

  testWidgets('M-2 disableAnimations ve enabled:false animasyonsuz', (t) async {
    await t.pumpWidget(
      _host(const FadeSlideIn(child: Text('a')), noAnim: true),
    );
    expect(find.byType(Opacity), findsNothing);
    await t.pumpWidget(
      _host(const FadeSlideIn(enabled: false, child: Text('b'))),
    );
    expect(find.byType(Opacity), findsNothing);
  });

  testWidgets('M-3 opaklık 0 iken anlam ağacında kalır', (t) async {
    final h = t.ensureSemantics();
    await t.pumpWidget(_host(const FadeSlideIn(child: Text('Merhaba'))));
    expect(_opacity(t), 0);
    expect(find.bySemanticsLabel('Merhaba'), findsOneWidget);
    await t.pump(AppMotion.normal);
    h.dispose();
  });

  test('M-4 AppMotion değerleri ve gecikme', () {
    expect(AppMotion.fast.inMilliseconds, 180);
    expect(AppMotion.normal.inMilliseconds, 360);
    expect(AppMotion.slow.inMilliseconds, 600);
    expect(AppMotion.delayFor(3), AppMotion.stagger * 3);
    expect(AppMotion.maxStaggered, 8);
  });

  testWidgets('M-4b staggered: sınırdan sonra animasyonsuz', (t) async {
    await t.pumpWidget(
      _host(
        Column(
          children: [
            FadeSlideIn.staggered(0, child: const Text('a')),
            FadeSlideIn.staggered(
              AppMotion.maxStaggered,
              child: const Text('b'),
            ),
          ],
        ),
      ),
    );
    expect(find.byType(Opacity), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
  });

  Future<List<MethodCall>> pumpBar(
    WidgetTester t,
    UserRole role, {
    int start = 0,
  }) async {
    final calls = <MethodCall>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (c) async {
        calls.add(c);
        return null;
      },
    );
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final tabs = const StaticRoleAccess().tabsFor(role);
    var selected = start;
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: StatefulBuilder(
          builder: (c, set) => Scaffold(
            bottomNavigationBar: FloatingNavBar(
              selectedIndex: selected,
              tabs: tabs,
              onSelected: (i) => set(() => selected = i),
            ),
          ),
        ),
      ),
    );
    return calls;
  }

  testWidgets('M-5 çubuk: roldan sekme sayısı, M3 NavigationBar korunur', (
    t,
  ) async {
    await pumpBar(t, UserRole.user);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(5));
    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(find.byIcon(Icons.add), findsOneWidget); // İlan Ver özel hapı
  });

  testWidgets(
    'M-6 gösterge: İlan Ver seçiliyken şeffaf, diğerinde primaryContainer',
    (t) async {
      await pumpBar(t, UserRole.user);
      Color? ind() =>
          t.widget<NavigationBar>(find.byType(NavigationBar)).indicatorColor;
      final theme = t.widget<MaterialApp>(find.byType(MaterialApp)).theme!;
      final data = NavigationBarTheme.of(t.element(find.byType(NavigationBar)));
      expect(data.indicatorColor, theme.colorScheme.primaryContainer);
      await t.tap(find.text('İlan Ver'));
      await t.pumpAndSettle();
      expect(
        NavigationBarTheme.of(
          t.element(find.byType(NavigationBar)),
        ).indicatorColor,
        Colors.transparent,
      );
      expect(ind(), isNull); // bileşen kendi rengini temadan alır
    },
  );

  testWidgets(
    'M-7 sekme değişimi dokunsal geri bildirim verir, aynı sekme vermez',
    (t) async {
      final calls = await pumpBar(t, UserRole.user);
      await t.tap(find.text('İlanlar'));
      await t.pumpAndSettle();
      expect(
        calls.where((c) => c.method == 'HapticFeedback.vibrate').length,
        1,
      );
      await t.tap(find.text('İlanlar'));
      await t.pumpAndSettle();
      expect(
        calls.where((c) => c.method == 'HapticFeedback.vibrate').length,
        1,
      );
    },
  );

  testWidgets('M-8 kabukta sekme geçişi solarak gelir, durum korunur', (
    t,
  ) async {
    final a = FakeAuthProvider()..profile = testUser(role: UserRole.user);
    int builds = 0;
    await t.pumpWidget(
      wrapAll(
        AppShell(
          pageBuilder: (tab, open) {
            builds++;
            return Text('sayfa-${tab.name}');
          },
        ),
        a,
      ),
    );
    await t.pumpAndSettle();
    final before = builds;
    await t.tap(find.text('İlanlar'));
    await t.pump(const Duration(milliseconds: 60));
    final fade = t.widget<FadeTransition>(
      find
          .descendant(
            of: find.byType(AppShell),
            matching: find.byType(FadeTransition),
          )
          .first,
    );
    expect(fade.opacity.value, lessThan(1));
    await t.pumpAndSettle();
    expect(fade.opacity.value, 1);
    expect(
      find.text('sayfa-home', skipOffstage: false),
      findsOneWidget,
    ); // durum korunur
    expect(builds >= before, isTrue);
  });

  testWidgets('M-9 sekme seçilince FadeSlideIn yeniden oynar, durum korunur', (
    t,
  ) async {
    final a = FakeAuthProvider()..profile = testUser(role: UserRole.user);
    await t.pumpWidget(
      wrapAll(
        AppShell(
          pageBuilder: (tab, open) => tab == AppTab.items
              ? const Column(
                  children: [
                    FadeSlideIn(child: Text('liste')),
                    TextField(key: ValueKey('arama')),
                  ],
                )
              : const Text('diğer'),
        ),
        a,
      ),
    );
    await t.pumpAndSettle(); // açılışta tüm sekmelerin animasyonu bitti
    double opacityOfListe() => t
        .widget<Opacity>(
          find.descendant(
            of: find.byType(FadeSlideIn, skipOffstage: false),
            matching: find.byType(Opacity, skipOffstage: false),
          ),
        )
        .opacity;
    expect(opacityOfListe(), 1);
    await t.tap(find.text('İlanlar'));
    await t.pump(); // seçim
    await t.pump(const Duration(milliseconds: 80));
    expect(opacityOfListe(), lessThan(1)); // yeniden oynuyor
    await t.pumpAndSettle();
    expect(opacityOfListe(), 1);
    // Durum korunur: yazılan metin sekme dönüşünde kaybolmaz.
    await t.enterText(find.byKey(const ValueKey('arama')), 'abc');
    await t.tap(find.text('Ana Sayfa'));
    await t.pumpAndSettle();
    await t.tap(find.text('İlanlar'));
    await t.pumpAndSettle();
    expect(find.text('abc'), findsOneWidget);
  });
}

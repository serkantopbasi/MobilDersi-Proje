import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/core/app_theme.dart';
import 'package:mobil_ders_projesi/providers/auth_provider.dart';
import 'package:mobil_ders_projesi/screens/auth/login_screen.dart';
import 'package:provider/provider.dart';

import 'helpers/fake_auth_provider.dart';

Future<FakeAuthProvider> _pump(
  WidgetTester tester, {
  Size size = const Size(400, 800),
  ThemeData? theme,
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final fake = FakeAuthProvider();
  await tester.pumpWidget(
    ChangeNotifierProvider<AuthProvider>.value(
      value: fake,
      child: MaterialApp(
        theme: theme ?? AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const LoginScreen(),
      ),
    ),
  );
  return fake;
}

Finder get _emailField => find.widgetWithText(TextFormField, 'E-posta');
Finder get _passwordField => find.widgetWithText(TextFormField, 'Şifre');
Finder get _loginButton => find.byType(FilledButton);

EditableText _editable(WidgetTester tester, Finder field) => tester
    .widget<EditableText>(
        find.descendant(of: field, matching: find.byType(EditableText)));

void main() {
  testWidgets('W-1 boş alanlar: doğrulama hataları, istek yok', (tester) async {
    final fake = await _pump(tester);
    await tester.tap(_loginButton);
    await tester.pump();
    expect(find.text('E-posta gerekli.'), findsOneWidget);
    expect(find.text('Şifre gerekli.'), findsOneWidget);
    expect(fake.signInCalls, isEmpty);
  });

  testWidgets('W-2 geçersiz e-posta uyarısı', (tester) async {
    final fake = await _pump(tester);
    await tester.enterText(_emailField, 'abc');
    await tester.enterText(_passwordField, '123456');
    await tester.tap(_loginButton);
    await tester.pump();
    expect(find.text('Geçerli bir e-posta girin.'), findsOneWidget);
    expect(fake.signInCalls, isEmpty);
  });

  testWidgets('W-3 geçerli bilgiler: signIn bir kez, e-posta kırpılmış, şifre değişmemiş',
      (tester) async {
    final fake = await _pump(tester);
    await tester.enterText(_emailField, '  ali@ornek.com  ');
    await tester.enterText(_passwordField, ' sifre1 ');
    await tester.tap(_loginButton);
    await tester.pump();
    expect(fake.signInCalls, hasLength(1));
    expect(fake.signInCalls.single[0], 'ali@ornek.com');
    expect(fake.signInCalls.single[1], ' sifre1 ');
  });

  testWidgets('W-4 busy: buton, gösterge ve alanlar devre dışı', (tester) async {
    final fake = await _pump(tester);
    fake.busy = true;
    fake.notifyListeners();
    await tester.pump();
    expect(tester.widget<FilledButton>(_loginButton).onPressed, isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(tester.widget<TextField>(find.descendant(of: _emailField, matching: find.byType(TextField))).enabled, isFalse);
    expect(tester.widget<TextField>(find.descendant(of: _passwordField, matching: find.byType(TextField))).enabled, isFalse);
  });

  testWidgets('W-5 hata bandı görünür', (tester) async {
    final fake = await _pump(tester);
    fake.error = 'E-posta veya şifre hatalı.';
    fake.notifyListeners();
    await tester.pump();
    expect(find.text('E-posta veya şifre hatalı.'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
  });

  testWidgets('W-6 göz ikonu şifreyi gösterir/gizler, ipucu değişir', (tester) async {
    await _pump(tester);
    expect(_editable(tester, _passwordField).obscureText, isTrue);
    await tester.tap(find.byTooltip('Şifreyi göster'));
    await tester.pump();
    expect(_editable(tester, _passwordField).obscureText, isFalse);
    expect(find.byTooltip('Şifreyi gizle'), findsOneWidget);
  });

  testWidgets('W-7 şifremi unuttum + boş e-posta: uyarı, istek yok', (tester) async {
    final fake = await _pump(tester);
    await tester.tap(find.text('Şifremi unuttum'));
    await tester.pump();
    expect(find.text('Önce e-posta adresini yaz.'), findsOneWidget);
    expect(fake.resetCalls, isEmpty);
  });

  testWidgets('W-8 şifremi unuttum + geçerli e-posta: istek ve başarı mesajı',
      (tester) async {
    final fake = await _pump(tester);
    await tester.enterText(_emailField, 'ali@ornek.com');
    await tester.tap(find.text('Şifremi unuttum'));
    await tester.pump();
    await tester.pump();
    expect(fake.resetCalls, ['ali@ornek.com']);
    expect(find.text('Şifre sıfırlama bağlantısı e-postana gönderildi.'),
        findsOneWidget);
  });

  testWidgets('W-9 e-postada klavye "ileri": odak şifreye geçer', (tester) async {
    await _pump(tester);
    await tester.tap(_emailField);
    await tester.enterText(_emailField, 'ali@ornek.com');
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    expect(_editable(tester, _passwordField).focusNode.hasFocus, isTrue);
  });

  testWidgets('W-10 şifrede klavye "bitti": form gönderilir', (tester) async {
    final fake = await _pump(tester);
    await tester.enterText(_emailField, 'ali@ornek.com');
    await tester.tap(_passwordField);
    await tester.enterText(_passwordField, '123456');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(fake.signInCalls, hasLength(1));
  });

  testWidgets('W-11 kimlik hatası: şifre temizlenir, e-posta korunur', (tester) async {
    final fake = await _pump(tester);
    fake.signInSucceeds = false;
    fake.failWithCredentialError = true;
    await tester.enterText(_emailField, 'ali@ornek.com');
    await tester.enterText(_passwordField, 'yanlis1');
    await tester.tap(_loginButton);
    await tester.pump();
    await tester.pump();
    expect(_editable(tester, _passwordField).controller.text, isEmpty);
    expect(_editable(tester, _emailField).controller.text, 'ali@ornek.com');
    expect(_editable(tester, _passwordField).focusNode.hasFocus, isTrue);
    expect(find.text('Şifre gerekli.'), findsNothing); // temizleme hata göstermemeli
  });

  testWidgets('W-12 kilitli: buton devre dışı, geri sayım görünür', (tester) async {
    final fake = await _pump(tester);
    fake.locked = true;
    fake.remaining = const Duration(seconds: 28);
    fake.notifyListeners();
    await tester.pump();
    expect(find.text('Tekrar dene (28)'), findsOneWidget);
    expect(tester.widget<FilledButton>(_loginButton).onPressed, isNull);
    await tester.pumpWidget(const SizedBox()); // zamanlayıcıyı sonlandır
  });

  testWidgets('W-13 320x568 ekranda taşma yok', (tester) async {
    await _pump(tester, size: const Size(320, 568));
    expect(tester.takeException(), isNull);
  });

  testWidgets('W-14 yatay 640x360 ekranda taşma yok', (tester) async {
    await _pump(tester, size: const Size(640, 360));
    expect(tester.takeException(), isNull);
  });

  testWidgets('W-15 metin ölçeği 2.0, 360x640: taşma yok', (tester) async {
    final fake = await _pump(tester, size: const Size(360, 640), textScale: 2.0);
    fake.error = 'E-posta veya şifre hatalı.';
    fake.notifyListeners();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('W-16 koyu temada hatasız çizilir', (tester) async {
    await _pump(tester, theme: AppTheme.dark());
    expect(find.text('Giriş yap'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

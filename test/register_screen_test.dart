import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/core/app_theme.dart';
import 'package:mobil_ders_projesi/providers/auth_provider.dart';
import 'package:mobil_ders_projesi/screens/auth/register_screen.dart';
import 'package:provider/provider.dart';

import 'helpers/fake_auth_provider.dart';

Future<FakeAuthProvider> _pump(
  WidgetTester tester, {
  Size size = const Size(400, 900),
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
        home: const RegisterScreen(),
      ),
    ),
  );
  return fake;
}

Finder get _name => find.widgetWithText(TextFormField, 'Ad soyad');
Finder get _email => find.widgetWithText(TextFormField, 'E-posta');
Finder get _pass => find.widgetWithText(TextFormField, 'Şifre');
Finder get _confirm => find.widgetWithText(TextFormField, 'Şifre tekrar');
Finder get _submitBtn => find.byType(FilledButton);

EditableText _editable(WidgetTester tester, Finder field) => tester
    .widget<EditableText>(
        find.descendant(of: field, matching: find.byType(EditableText)));

TextField _textField(WidgetTester tester, Finder field) => tester.widget<TextField>(
    find.descendant(of: field, matching: find.byType(TextField)));

Future<void> _fillValid(WidgetTester tester) async {
  await tester.enterText(_name, 'Ali Veli');
  await tester.enterText(_email, 'ali@ornek.com');
  await tester.enterText(_pass, 'Sifre123');
  await tester.enterText(_confirm, 'Sifre123');
}

void main() {
  testWidgets('R-1 boş gönder: 4 alan hatası, istek yok', (tester) async {
    final fake = await _pump(tester);
    await tester.tap(_submitBtn);
    await tester.pump();
    expect(find.text('Ad soyad gerekli.'), findsOneWidget);
    expect(find.text('E-posta gerekli.'), findsOneWidget);
    expect(find.text('Şifre gerekli.'), findsOneWidget);
    expect(find.text('Şifreler eşleşmiyor.'), findsNothing); // ikisi de boş → eşit
    expect(fake.registerCalls, isEmpty);
  });

  testWidgets('R-2 geçersiz ad uyarısı', (tester) async {
    final fake = await _pump(tester);
    await _fillValid(tester);
    await tester.enterText(_name, 'Ali123');
    await tester.tap(_submitBtn);
    await tester.pump();
    expect(find.text('Ad soyad yalnızca harf içermeli.'), findsOneWidget);
    await tester.enterText(_name, 'A');
    await tester.pump();
    expect(find.text('Ad soyad 2–60 karakter olmalı.'), findsOneWidget);
    expect(fake.registerCalls, isEmpty);
  });

  testWidgets('R-3 zayıf şifre kuralı: harf ve rakam zorunlu', (tester) async {
    final fake = await _pump(tester);
    await _fillValid(tester);
    await tester.enterText(_pass, 'abcdefgh');
    await tester.enterText(_confirm, 'abcdefgh');
    await tester.tap(_submitBtn);
    await tester.pump();
    expect(find.text('Şifre en az bir harf ve bir rakam içermeli.'),
        findsOneWidget);
    expect(fake.registerCalls, isEmpty);
  });

  testWidgets('R-4 şifre tekrarı uyuşmuyor: uyarı, istek yok', (tester) async {
    final fake = await _pump(tester);
    await _fillValid(tester);
    await tester.enterText(_confirm, 'Sifre124');
    await tester.tap(_submitBtn);
    await tester.pump();
    expect(find.text('Şifreler eşleşmiyor.'), findsOneWidget);
    expect(fake.registerCalls, isEmpty);
  });

  testWidgets('R-5 geçerli gönderim: ad normalize, e-posta küçük harf, şifre aynen',
      (tester) async {
    final fake = await _pump(tester);
    await tester.enterText(_name, '  Ali    Veli ');
    await tester.enterText(_email, '  Ali@Ornek.COM ');
    await tester.enterText(_pass, ' Sifre123');
    await tester.enterText(_confirm, ' Sifre123');
    await tester.tap(_submitBtn);
    await tester.pump();
    expect(fake.registerCalls, hasLength(1));
    expect(fake.registerCalls.single, ['Ali Veli', 'ali@ornek.com', ' Sifre123']);
  });

  testWidgets('R-6 busy: buton ve tüm alanlar devre dışı', (tester) async {
    final fake = await _pump(tester);
    fake.busy = true;
    fake.notifyListeners();
    await tester.pump();
    expect(tester.widget<FilledButton>(_submitBtn).onPressed, isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    for (final f in [_name, _email, _pass, _confirm]) {
      expect(_textField(tester, f).enabled, isFalse);
    }
  });

  testWidgets('R-7 email-already-in-use: hata bandı, odak e-postada, şifreler korunur',
      (tester) async {
    final fake = await _pump(tester);
    fake.registerSucceeds = false;
    await _fillValid(tester);
    await tester.tap(_submitBtn);
    await tester.pump();
    await tester.pump();
    expect(find.text('Bu e-posta ile zaten bir hesap var.'), findsOneWidget);
    expect(_editable(tester, _email).focusNode.hasFocus, isTrue);
    expect(_editable(tester, _pass).controller.text, 'Sifre123');
    expect(_editable(tester, _confirm).controller.text, 'Sifre123');
  });

  testWidgets('R-8 şifre gücü göstergesi', (tester) async {
    await _pump(tester);
    expect(find.textContaining('Şifre gücü'), findsNothing); // boşken gizli
    await tester.enterText(_pass, 'abc');
    await tester.pump();
    expect(find.text('Şifre gücü: Zayıf'), findsOneWidget);
    await tester.enterText(_pass, 'Abcdef12');
    await tester.pump();
    expect(find.text('Şifre gücü: Orta'), findsOneWidget);
    await tester.enterText(_pass, 'Abcdef12!xyz');
    await tester.pump();
    expect(find.text('Şifre gücü: Güçlü'), findsOneWidget);
  });

  testWidgets('R-9 klavye zinciri: ad "ileri" → e-posta odaklanır', (tester) async {
    await _pump(tester);
    await tester.tap(_name);
    await tester.enterText(_name, 'Ali Veli');
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    expect(_editable(tester, _email).focusNode.hasFocus, isTrue);
  });

  testWidgets('R-10 göz ikonu iki şifre alanını birden gösterir/gizler',
      (tester) async {
    await _pump(tester);
    expect(_editable(tester, _pass).obscureText, isTrue);
    expect(_editable(tester, _confirm).obscureText, isTrue);
    await tester.tap(find.byTooltip('Şifreyi göster'));
    await tester.pump();
    expect(_editable(tester, _pass).obscureText, isFalse);
    expect(_editable(tester, _confirm).obscureText, isFalse);
  });

  testWidgets('R-11 şifre değişince dolu tekrar alanı yeniden doğrulanır',
      (tester) async {
    await _pump(tester);
    await tester.enterText(_pass, 'Sifre123');
    await tester.enterText(_confirm, 'Sifre123');
    await tester.pump();
    expect(find.text('Şifreler eşleşmiyor.'), findsNothing);
    await tester.enterText(_pass, 'Sifre124');
    await tester.pump();
    expect(find.text('Şifreler eşleşmiyor.'), findsOneWidget);
  });

  testWidgets('R-12 320x568 ekranda taşma yok', (tester) async {
    await _pump(tester, size: const Size(320, 568));
    expect(tester.takeException(), isNull);
  });

  testWidgets('R-13 yatay 640x360 ekranda taşma yok', (tester) async {
    await _pump(tester, size: const Size(640, 360));
    expect(tester.takeException(), isNull);
  });

  testWidgets('R-14 metin ölçeği 2.0, 360x640: taşma yok', (tester) async {
    final fake = await _pump(tester, size: const Size(360, 640), textScale: 2.0);
    fake.error = 'Bu e-posta ile zaten bir hesap var.';
    fake.notifyListeners();
    await tester.enterText(_pass, 'Abcdef12!xyz');
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('R-15 koyu temada hatasız çizilir', (tester) async {
    await _pump(tester, theme: AppTheme.dark());
    expect(find.text('Hesap oluştur'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

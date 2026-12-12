import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/providers/auth_provider.dart';
import 'package:mobil_ders_projesi/screens/auth/login_screen.dart';
import 'package:provider/provider.dart';

/// Firebase gerektirmeyen sahte provider. Çağrıları kaydeder.
class FakeAuthProvider extends ChangeNotifier implements AuthProvider {
  @override
  bool initializing = false;
  @override
  bool busy = false;
  @override
  String? error;
  @override
  User? firebaseUser;
  @override
  AppUser? profile;
  @override
  bool get isSignedIn => firebaseUser != null;

  final signInCalls = <List<String>>[];
  final resetCalls = <String>[];

  @override
  Future<bool> signIn(String email, String password) async {
    signInCalls.add([email, password]);
    return true;
  }

  @override
  Future<bool> sendPasswordReset(String email) async {
    resetCalls.add(email);
    return true;
  }

  @override
  Future<bool> register(String name, String email, String password) async =>
      true;

  @override
  Future<void> signOut() async {}

  @override
  void clearError() {
    if (error != null) {
      error = null;
      notifyListeners();
    }
  }
}

Future<FakeAuthProvider> _pump(WidgetTester tester) async {
  final fake = FakeAuthProvider();
  await tester.pumpWidget(
    ChangeNotifierProvider<AuthProvider>.value(
      value: fake,
      child: const MaterialApp(home: LoginScreen()),
    ),
  );
  return fake;
}

Finder get _emailField => find.widgetWithText(TextFormField, 'E-posta');
Finder get _passwordField => find.widgetWithText(TextFormField, 'Şifre');
Finder get _loginButton => find.widgetWithText(FilledButton, 'Giriş yap');

void main() {
  testWidgets('1. boş alanlarla giriş: doğrulama hataları görünür, istek atılmaz',
      (tester) async {
    final fake = await _pump(tester);
    await tester.tap(_loginButton);
    await tester.pump();
    expect(find.text('E-posta gerekli.'), findsOneWidget);
    expect(find.text('Şifre gerekli.'), findsOneWidget);
    expect(fake.signInCalls, isEmpty);
  });

  testWidgets('2. geçersiz e-posta uyarısı', (tester) async {
    final fake = await _pump(tester);
    await tester.enterText(_emailField, 'abc');
    await tester.enterText(_passwordField, '123456');
    await tester.tap(_loginButton);
    await tester.pump();
    expect(find.text('Geçerli bir e-posta girin.'), findsOneWidget);
    expect(fake.signInCalls, isEmpty);
  });

  testWidgets('3. geçerli bilgiler: signIn bir kez, e-posta kırpılmış, şifre kırpılmamış',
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

  testWidgets('4. busy iken buton devre dışı ve gösterge görünür', (tester) async {
    final fake = await _pump(tester);
    fake.busy = true;
    fake.notifyListeners();
    await tester.pump();
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('5. hata mesajı görünür', (tester) async {
    final fake = await _pump(tester);
    fake.error = 'E-posta veya şifre hatalı.';
    fake.notifyListeners();
    await tester.pump();
    expect(find.text('E-posta veya şifre hatalı.'), findsOneWidget);
  });

  testWidgets('6. göz ikonu şifreyi gösterir/gizler', (tester) async {
    await _pump(tester);
    bool obscured() => tester
        .widget<EditableText>(
            find.descendant(of: _passwordField, matching: find.byType(EditableText)))
        .obscureText;
    expect(obscured(), isTrue);
    await tester.tap(find.byIcon(Icons.visibility_outlined));
    await tester.pump();
    expect(obscured(), isFalse);
  });

  testWidgets('7. şifremi unuttum, e-posta boşken uyarı verir ve istek atmaz',
      (tester) async {
    final fake = await _pump(tester);
    await tester.tap(find.text('Şifremi unuttum'));
    await tester.pump();
    expect(find.text('Önce e-posta adresini yaz.'), findsOneWidget);
    expect(fake.resetCalls, isEmpty);
  });

  testWidgets('8. şifremi unuttum, geçerli e-postayla sıfırlama ister',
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
}

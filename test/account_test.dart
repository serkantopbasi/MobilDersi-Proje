import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/repositories/account_repository.dart';
import 'package:mobil_ders_projesi/screens/profile/delete_account_screen.dart';
import 'package:mobil_ders_projesi/screens/profile/profile_stub_screen.dart';
import 'package:provider/provider.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/pump_app.dart';

class _Fake implements AccountRepository {
  String? block;
  bool wrongPassword = false;
  final deleted = <String>[];

  @override
  Future<void> reauthenticate(String password) async {
    if (wrongPassword) throw FirebaseAuthException(code: 'wrong-password');
  }

  @override
  Future<String?> blocker(String uid) async => block;

  @override
  Future<void> deleteAccount(String uid) async => deleted.add(uid);
}

Future<void> _submit(WidgetTester t, _Fake repo) async {
  await t.pumpWidget(
    Provider<AccountRepository>.value(
      value: repo,
      child: wrap(const DeleteAccountScreen(uid: 'u1'), FakeAuthProvider()),
    ),
  );
  await t.enterText(find.byType(TextField), 'sifre123');
  await t.ensureVisible(find.text('Hesabımı kalıcı olarak sil'));
  await t.tap(find.text('Hesabımı kalıcı olarak sil'));
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('AD-T1 süren teslim silmeyi durdurur', (t) async {
    final repo = _Fake()..block = 'Süren bir teslim var.';
    await _submit(t, repo);
    expect(find.text('Süren bir teslim var.'), findsOneWidget);
    expect(repo.deleted, isEmpty);
  });

  testWidgets('AD-T2 yanlış şifre silmez', (t) async {
    final repo = _Fake()..wrongPassword = true;
    await _submit(t, repo);
    expect(find.text('Şifre hatalı.'), findsOneWidget);
    expect(repo.deleted, isEmpty);
  });

  testWidgets('AD-T2 onaydan sonra silinir', (t) async {
    final repo = _Fake();
    await _submit(t, repo);
    expect(repo.deleted, isEmpty);
    await t.tap(find.text('Sil'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(repo.deleted, ['u1']);
  });

  for (final role in [UserRole.user, UserRole.moderator]) {
    testWidgets('AD-T3 düğme görünürlüğü: ${role.name}', (t) async {
      await t.pumpWidget(
        wrap(
          const ProfileStubScreen(),
          FakeAuthProvider()..profile = testUser(role: role),
        ),
      );
      await t.pumpAndSettle();
      await t.drag(find.byType(ListView), const Offset(0, -1500));
      await t.pumpAndSettle();
      expect(
        find.text('Hesabımı sil'),
        role == UserRole.user ? findsOneWidget : findsNothing,
      );
    });
  }
}

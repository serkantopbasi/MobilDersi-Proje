/// Aşama 7 simülatör testleri (docs/test-rules.md §3).
/// Yalnız yerel Auth ve Firestore emülatörüne bağlanır.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mobil_ders_projesi/main.dart';
import 'package:mobil_ders_projesi/models/item.dart';
import 'package:mobil_ders_projesi/providers/claims_provider.dart';
import 'package:mobil_ders_projesi/providers/items_provider.dart';
import 'package:mobil_ders_projesi/providers/messages_provider.dart';
import 'package:mobil_ders_projesi/providers/photo_provider.dart';
import 'package:mobil_ders_projesi/providers/reference_provider.dart';
import 'package:mobil_ders_projesi/repositories/photo_repository.dart';
import 'package:mobil_ders_projesi/screens/shell/app_shell.dart';
import 'package:provider/provider.dart';

const _project = 'mobilders-app';
const _docs = 'projects/$_project/databases/(default)/documents';
const _password = 'Deneme123!';
final _uid = <String, String>{};

// ------------------------------------------------------------ emülatör (REST)
Future<Map<String, dynamic>> _http(
  String method,
  String url, [
  Object? body,
]) async {
  final client = HttpClient();
  final req = await client.openUrl(method, Uri.parse(url));
  req.headers.set('Authorization', 'Bearer owner');
  if (body != null) {
    req.headers.contentType = ContentType.json;
    req.add(utf8.encode(jsonEncode(body)));
  }
  final res = await req.close();
  final text = await res.transform(utf8.decoder).join();
  client.close();
  if (res.statusCode == 404) return {};
  if (res.statusCode >= 300) throw StateError('$method $url: $text');
  return text.isEmpty ? {} : jsonDecode(text) as Map<String, dynamic>;
}

Object _enc(Object? v) => switch (v) {
  null => {'nullValue': null},
  bool b => {'booleanValue': b},
  int i => {'integerValue': '$i'},
  String s => {'stringValue': s},
  DateTime d => {'timestampValue': d.toUtc().toIso8601String()},
  List l => {
    'arrayValue': {'values': l.map(_enc).toList()},
  },
  Map m => {
    'mapValue': {
      'fields': {for (final e in m.entries) e.key: _enc(e.value)},
    },
  },
  _ => throw ArgumentError('$v'),
};

Object? _dec(Map<String, dynamic> v) => switch (v.keys.first) {
  'integerValue' => int.parse(v.values.first as String),
  'arrayValue' => [
    for (final x in (v.values.first['values'] ?? []) as List)
      _dec(x as Map<String, dynamic>),
  ],
  _ => v.values.first,
};

Future<void> _seed(String path, Map<String, Object?> data) => _http(
  'PATCH',
  'http://127.0.0.1:8080/v1/$_docs/$path',
  {
    'fields': {for (final e in data.entries) e.key: _enc(e.value)},
  },
);

Future<Map<String, Object?>?> _get(String path) async {
  final d = await _http('GET', 'http://127.0.0.1:8080/v1/$_docs/$path');
  final f = d['fields'] as Map<String, dynamic>?;
  if (f == null) return null;
  return {
    for (final e in f.entries) e.key: _dec(e.value as Map<String, dynamic>),
  };
}

DateTime _day(int offset) => DateTime.now().add(Duration(days: offset));

Future<void> _account(String key, String role) async {
  final r = await _http(
    'POST',
    'http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signUp?key=fake',
    {'email': '$key@example.test', 'password': _password},
  );
  _uid[key] = r['localId'] as String;
  await _seed('users/${_uid[key]}', {
    'email': '$key@example.test',
    'displayName': '${key[0].toUpperCase()}${key.substring(1)} Kisi',
    'role': role,
    'createdAt': DateTime.now(),
  });
}

Future<void> _item(
  String id, {
  required String owner,
  String type = 'found',
  String status = 'active',
  String? title,
  int eventDays = -2,
  int expiresDays = 30,
}) => _seed('items/$id', {
  'type': type,
  'status': status,
  'title': title ?? 'Ilan $id',
  'description': 'Deneme aciklamasi $id icin.',
  'categoryId': 'cuzdan',
  'categoryName': 'Cüzdan',
  'districtId': 'battalgazi',
  'districtName': 'Battalgazi',
  'eventDate': _day(eventDays),
  'keywords': ['deneme'],
  'photoCount': 0,
  'reportCount': 0,
  'expiresAt': _day(expiresDays),
  'createdBy': _uid[owner],
  'createdAt': _day(-1),
  'updatedAt': _day(-1),
});

// ------------------------------------------------------------ arayüz yardımcıları
Future<void> _wait(WidgetTester t, Finder f, {int seconds = 20}) async {
  for (var i = 0; i < seconds * 10; i++) {
    await t.pump(const Duration(milliseconds: 100));
    if (f.evaluate().isNotEmpty) return;
  }
  final seen = [
    for (final w in t.widgetList<Text>(find.byType(Text))) w.data,
  ].nonNulls.take(60).join(' | ');
  fail('Bulunamadı: $f\nEkrandaki metinler: $seen');
}

Future<void> _until(
  WidgetTester t,
  Future<bool> Function() ok,
  String what,
) async {
  for (var i = 0; i < 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
    if (await ok()) return;
  }
  fail('Gerçekleşmedi: $what');
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await _wait(t, f);
  await t.ensureVisible(f.first);
  await _settle(t);
  await t.tap(f.first);
  await _settle(t);
}

Future<void> _tapText(WidgetTester t, String s) => _tap(t, find.text(s));

/// Tembel listede aşağıdaki bir öğeyi görünür yapar.
Future<void> _scrollTo(WidgetTester t, Finder f) async {
  final size = t.view.physicalSize / t.view.devicePixelRatio;
  for (var i = 0; i < 40 && f.evaluate().isEmpty; i++) {
    await t.dragFrom(
      Offset(size.width - 8, size.height * 0.7),
      const Offset(0, -300),
    );
    await _settle(t);
  }
  await _wait(t, f, seconds: 3);
  await t.ensureVisible(f.first);
  await _settle(t);
}

Future<void> _start(WidgetTester t, String? who) async {
  await FirebaseAuth.instance.signOut();
  if (who != null) {
    await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: '$who@example.test',
      password: _password,
    );
  }
  await t.pumpWidget(const SizedBox.shrink());
  await t.pumpWidget(MyApp(key: UniqueKey()));
  await _wait(t, find.byType(AppShell));
  await _settle(t);
}

// Üstte başka ekran açıkken kabuk sahne dışındadır.
T _read<T>(WidgetTester t) => Provider.of<T>(
  t.element(find.byType(AppShell, skipOffstage: false)),
  listen: false,
);

Future<void> _switch(WidgetTester t, String who) => _start(t, who);

Future<void> _back(WidgetTester t) async {
  t.state<NavigatorState>(find.byType(Navigator).first).pop();
  await _settle(t);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Firebase.initializeApp();
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: false,
    );
    await FirebaseAuth.instance.useAuthEmulator('127.0.0.1', 9099);
    FirebaseFirestore.instance.useFirestoreEmulator('127.0.0.1', 8080);
    await _http(
      'DELETE',
      'http://127.0.0.1:9099/emulator/v1/projects/$_project/accounts',
    );
    await _http('DELETE', 'http://127.0.0.1:8080/emulator/v1/$_docs');
    await _account('admin', 'admin');
    await _account('mod', 'moderator');
    for (final k in ['bulan', 'sahip', 'ucuncu', 'kurban']) {
      await _account(k, 'user');
    }
    await _seed('categories/cuzdan', {
      'name': 'Cüzdan',
      'icon': 'wallet',
      'order': 1,
      'isActive': true,
    });
    await _seed('districts/battalgazi', {
      'name': 'Battalgazi',
      'isActive': true,
    });
  });

  testWidgets('S-1 kayıt olma', (t) async {
    await _start(t, null);
    await _tap(t, find.byTooltip('Giriş yap veya kayıt ol'));
    await _tapText(t, 'Kayıt ol');
    await _wait(t, find.text('Ad soyad'));
    Finder field(String label) => find.widgetWithText(TextFormField, label);
    await t.enterText(field('Ad soyad'), 'Yeni Kisi');
    await t.enterText(field('E-posta'), 'yeni@example.test');
    await t.enterText(field('Şifre'), _password);
    await t.enterText(field('Şifre tekrar'), _password);
    await _tap(t, find.widgetWithText(FilledButton, 'Kayıt ol'));
    await _wait(t, find.textContaining('Merhaba, Yeni'));
    final uid = FirebaseAuth.instance.currentUser!.uid;
    expect((await _get('users/$uid'))!['role'], 'user');
  });

  testWidgets('S-2 üç şikayet ve kaldırma', (t) async {
    await _item('r1', owner: 'bulan', title: 'Sahte ilan denemesi');
    for (final who in ['sahip', 'ucuncu', 'kurban']) {
      await _start(t, who);
      await _tapText(t, 'İlanlar');
      await _tap(t, find.textContaining('Bulunan ('));
      await _tapText(t, 'Sahte ilan denemesi');
      await _tapText(t, 'Şikayet et');
      await _tapText(t, 'Spam');
      await _tapText(t, 'Gönder');
      await _wait(t, find.text('Şikayetin alındı. Teşekkürler.'));
    }
    expect((await _get('items/r1'))!['status'], 'under_review');
    await _switch(t, 'mod');
    await _tapText(t, 'Moderasyon');
    await _tap(t, find.textContaining('Şikayetler'));
    await _tapText(t, 'İlanı kaldır');
    await _tapText(t, 'Kaldır');
    await _until(
      t,
      () async => (await _get('items/r1'))!['status'] == 'removed',
      'ilan kaldırıldı',
    );
  });

  testWidgets('S-3 eşleşme', (t) async {
    await _item('l1', owner: 'sahip', type: 'lost', title: 'Kayip cuzdanim');
    await _item(
      'f1',
      owner: 'bulan',
      status: 'pending',
      title: 'Bulunan deri cuzdan',
    );
    await _start(t, 'mod');
    await _tapText(t, 'Moderasyon');
    await _tapText(t, 'Bulunan deri cuzdan');
    await _tapText(t, 'Onayla');
    await _until(
      t,
      () async => (await _get('matches/l1_f1'))?['status'] == 'suggested',
      'eşleşme önerisi yazıldı',
    );
    await _switch(t, 'sahip');
    await _scrollTo(t, find.text('Eşleşme önerilerim'));
    await _tapText(t, 'Eşleşme önerilerim');
    await _wait(t, find.textContaining('Kayip cuzdanim'));
    await _switch(t, 'mod');
    await _tapText(t, 'Moderasyon');
    await _tap(t, find.textContaining('Eşleşmeler'));
    await _tapText(t, 'Onayla');
    await _until(
      t,
      () async => (await _get('matches/l1_f1'))!['status'] == 'confirmed',
      'eşleşme onaylandı',
    );
  });

  testWidgets('S-4 yazılı ve sesli mesaj', (t) async {
    await _item('m1', owner: 'bulan', status: 'matched', title: 'Mesaj ilani');
    final cid = 'm1_${_uid['sahip']}';
    await _seed('claims/$cid', {
      'itemId': 'm1',
      'itemTitle': 'Mesaj ilani',
      'itemOwnerId': _uid['bulan'],
      'claimantId': _uid['sahip'],
      'claimantName': 'Sahip Kisi',
      'evidence': 'Icinde mavi anahtarlik var.',
      'status': 'approved',
      'createdAt': _day(-1),
      'updatedAt': _day(-1),
    });
    await _start(t, 'sahip');
    await _tapText(t, 'Taleplerim');
    await _tapText(t, 'Mesaj');
    await _wait(t, find.byType(TextField));
    await t.enterText(find.byType(TextField).last, 'Merhaba, ne zaman?');
    await _settle(t);
    await _tap(t, find.byTooltip('Gönder'));
    await _wait(t, find.text('Merhaba, ne zaman?'));
    await _until(
      t,
      () async =>
          (await _get('conversations/$cid'))?['lastMessage'] ==
          'Merhaba, ne zaman?',
      'mesaj yazıldı',
    );
    final claim = _read<ClaimsProvider>(t).myClaims.firstWhere(
      (c) => c.id == cid,
    );
    final messages = _read<MessagesProvider>(t);
    await messages.sendVoice(claim, Uint8List(2000), 3);
    await _settle(t);
    final list = await _http(
      'GET',
      'http://127.0.0.1:8080/v1/$_docs/conversations/$cid/messages',
    );
    expect((list['documents'] as List).length, 2, reason: 'yazı + ses');

    await _switch(t, 'bulan');
    await _tapText(t, 'Profil');
    await _tapText(t, 'Mesajlar');
    await _tap(t, find.textContaining('Mesaj ilani'));
    await _wait(t, find.text('Merhaba, ne zaman?'));
    await _until(
      t,
      () async {
        final c = await _get('conversations/$cid');
        final unread = (c!['unreadCount'] as Map)['fields'] as Map;
        return unread[_uid['bulan']]['integerValue'] == '0';
      },
      'okundu',
    );
  });

  testWidgets('S-5 fotoğraf', (t) async {
    // Fotoğraf yalnız onay öncesi (pending/rejected) ilana yazılabilir.
    await _item(
      'p1',
      owner: 'bulan',
      status: 'pending',
      title: 'Fotografli ilan',
    );
    await _start(t, 'bulan');
    // 1×1 PNG.
    final png = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
    );
    final photos = _read<PhotoProvider>(t);
    final draft = PhotoDraft()..items.add(PhotoSlot(png));
    expect(await photos.save('p1', _uid['bulan']!, draft), isTrue);
    expect((await _get('items/p1'))!['photoCount'], 1);
    await _tapText(t, 'İlanlarım');
    await _tap(t, find.textContaining('Onayda'));
    await _tapText(t, 'Fotografli ilan');
    await _wait(t, find.byType(Image));
  });

  testWidgets('S-6 yönetim', (t) async {
    await _start(t, 'admin');
    await _tapText(t, 'Yönetim');
    await _tapText(t, 'Kullanıcılar');
    await _wait(t, find.byType(TextField));
    await t.enterText(find.byType(TextField).last, 'kurban');
    await _settle(t);
    await _tapText(t, 'Engelle');
    await _tap(t, find.widgetWithText(FilledButton, 'Engelle'));
    await _until(
      t,
      () async => (await _get('users/${_uid['kurban']}'))!['isBlocked'] == true,
      'kullanıcı engellendi',
    );
    await _back(t);

    await _tapText(t, 'Ayarlar');
    await _wait(t, find.byType(TextFormField));
    await t.enterText(find.byType(TextFormField).first, '45');
    await _settle(t);
    await _scrollTo(t, find.widgetWithText(FilledButton, 'Kaydet'));
    await _tap(t, find.widgetWithText(FilledButton, 'Kaydet'));
    await _until(
      t,
      () async =>
          (await _get('app_settings/global'))?['itemValidityDays'] == 45,
      'ayar kaydedildi',
    );
    await _back(t);

    await _tapText(t, 'Roller ve yetkiler');
    await _tap(t, find.byKey(const ValueKey('user-create')));
    await _until(
      t,
      () async => await _get('role_permissions/user') != null,
      'rol menüsü kaydedildi',
    );
    await _back(t);

    await _tapText(t, 'İşlem günlüğü');
    await _wait(t, find.textContaining('Yapan:'));
    await _back(t);

    await _scrollTo(t, find.text('Raporlar').last);
    await _tapText(t, 'Raporlar');
    await _wait(t, find.text('Toplam'));
    await _scrollTo(t, find.text('Kategori dağılımı'));
    await _back(t);

    // Engellenen hesap yalnız engel ekranını görür.
    await FirebaseAuth.instance.signOut();
    await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: 'kurban@example.test',
      password: _password,
    );
    await _wait(t, find.textContaining('engellen'));
    await _seed('role_permissions/user', {
      'screens': ['home', 'items', 'create', 'notifications', 'profile'],
    });
  });

  testWidgets('S-7 süresi dolan ilanı yenileme', (t) async {
    await _item('e1', owner: 'bulan', title: 'Eski ilan', expiresDays: -1);
    await _start(t, 'bulan');
    await _tapText(t, 'İlanlarım');
    await _tap(t, find.textContaining('Diğer'));
    await _tapText(t, 'Eski ilan');
    await _scrollTo(t, find.text('Yeniden yayınla'));
    await _tapText(t, 'Yeniden yayınla');
    await _tapText(t, 'Onaya gönder');
    await _until(
      t,
      () async => (await _get('items/e1'))!['status'] == 'pending',
      'yeniden onaya gitti',
    );
  });

  testWidgets('S-8 tarih filtresi ve sayfalama', (t) async {
    for (var i = 0; i < 25; i++) {
      await _item(
        'z$i',
        owner: 'bulan',
        type: 'lost',
        title: 'Sayfa $i',
        eventDays: i < 3 ? -40 : -2,
      );
    }
    await _start(t, 'ucuncu');
    await _tapText(t, 'İlanlar');
    final items = _read<ItemsProvider>(t);
    await _until(
      t,
      () async => items.countOf(ItemType.lost) >= 25,
      '25 ilan yüklendi',
    );
    await _tap(t, find.textContaining('Kayıp ('));
    await _scrollTo(t, find.textContaining('Daha fazla göster'));
    await _tap(t, find.textContaining('Daha fazla göster'));
    items.setFilters(from: _day(-41), to: _day(-39));
    await _settle(t);
    await _wait(t, find.textContaining('Tarih:'));
    await _wait(t, find.text('Kayıp (3)'));
  });

  testWidgets('S-9 favoriler ve moderatör günlüğü', (t) async {
    await _item('fv', owner: 'bulan', title: 'Favori ilani');
    await _start(t, 'sahip');
    await _tapText(t, 'İlanlar');
    await _tap(t, find.textContaining('Bulunan ('));
    await _scrollTo(t, find.text('Favori ilani'));
    await _tapText(t, 'Favori ilani');
    await _tap(t, find.byTooltip('Favorilere ekle'));
    await _wait(t, find.byTooltip('Favorilerden çıkar'));
    await _back(t);
    await _tapText(t, 'Ana Sayfa');
    await _tapText(t, 'Favorilerim');
    await _wait(t, find.text('Favori ilani'));
    await _back(t);

    await _start(t, 'mod');
    await _tapText(t, 'Moderasyon');
    await _tap(t, find.byTooltip('İşlem günlüğü'));
    await _wait(t, find.textContaining('Yapan: '));
  });

  testWidgets('S-10 varsayılan veri yükleme', (t) async {
    await _start(t, 'admin');
    final ref = _read<ReferenceProvider>(t);
    await _until(t, () async => !ref.loading, 'tanımlar yüklendi');
    final written = await ref.seedDefaults();
    expect(written, greaterThanOrEqualTo(719), reason: ref.error);
    await _until(
      t,
      () async =>
          ref.neighborhoods.length >= 719 && ref.dropOffPoints.length >= 4,
      'mahalle ve teslim noktaları yazıldı',
    );
    // İkinci basışta yinelenmez.
    expect(await ref.seedDefaults(), 0, reason: ref.error);
  });
}


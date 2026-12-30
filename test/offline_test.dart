import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/core/connection_guard.dart';
import 'package:mobil_ders_projesi/core/data_errors.dart';
import 'package:mobil_ders_projesi/providers/items_provider.dart';

import 'helpers/fake_item_repository.dart';

FirebaseException fb(String code) =>
    FirebaseException(plugin: 'cloud_firestore', code: code);

void main() {
  test('CD-T1 sunucu yanıt vermezse bağlantı yok sayılır', () async {
    for (final probe in <Future<void> Function()>[
      () async => throw fb('unavailable'),
      () => Completer<void>().future,
    ]) {
      await expectLater(
        checkOnline(probe, timeout: const Duration(milliseconds: 20)),
        throwsA(predicate<Object>(isOffline)),
      );
    }
  });

  test(
    'CD-T2 yanıt geldiyse (yetki reddi dahil) yazmaya izin verilir',
    () async {
      await checkOnline(() async {});
      await checkOnline(() async => throw fb('permission-denied'));
    },
  );

  test('CD-T3 sağlayıcı açık mesajı gösterir', () async {
    final p = ItemsProvider(
      FakeItemRepository()..writeError = fb('unavailable'),
    );
    expect(await p.close('a'), isFalse);
    expect(p.error, offlineText);
    expect(p.busy, isFalse);
  });

  // Yeni bir depo yazması yoklamasız eklenirse yakalanır. Bildirim okundu
  // bilgisi ve eşleşme önerisi arka plan kaydıdır (docs/02 §6).
  test('CD-T5 kullanıcı yazması olan her depo yoklama kullanır', () {
    const background = {'notification_repository', 'match_repository'};
    final write = RegExp(
      r'\.(set|update|delete|commit)\(|runTransaction|\.add\(\{',
    );
    final missing = [
      for (final f in Directory(
        'lib/repositories',
      ).listSync().whereType<File>())
        if (!background.any(f.path.contains) &&
            !f.path.endsWith('audit_entry.dart') &&
            write.hasMatch(f.readAsStringSync()) &&
            !f.readAsStringSync().contains('whenOnline('))
          f.path,
    ];
    expect(missing, isEmpty);
  });
}

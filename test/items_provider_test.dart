import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/item.dart';
import 'package:mobil_ders_projesi/providers/items_provider.dart';

import 'helpers/fake_item_repository.dart';
import 'helpers/pump_app.dart';

final now = DateTime(2026, 12, 17, 12);

ItemDraft draft({
  String title = 'Siyah cüzdan',
  String desc = 'Siyah deri cüzdan, içinde kartlar var.',
  String cat = 'cuzdan',
  String dist = 'kale',
  DateTime? date,
  String? note,
}) =>
    ItemDraft(
      type: ItemType.lost,
      title: title,
      description: desc,
      categoryId: cat,
      categoryName: 'Cüzdan',
      districtId: dist,
      districtName: 'Kale',
      eventDate: date ?? DateTime(2026, 12, 10),
      currentLocationNote: note,
    );

Item it(String id, {ItemType type = ItemType.lost, ItemStatus status = ItemStatus.active,
    String title = 'Cüzdan', String cat = 'cuzdan', String dist = 'kale',
    String desc = 'açıklama burada yazıyor', DateTime? expires, DateTime? created, String distName = 'Kale', String catName = 'Cüzdan'}) =>
    testItem(
        id: id,
        type: type,
        status: status,
        title: title,
        categoryId: cat,
        categoryName: catName,
        districtId: dist,
        districtName: distName,
        description: desc,
        expiresAt: expires ?? DateTime(2027, 1, 1),
        createdAt: created);

Future<ItemsProvider> started(FakeItemRepository r, {bool staff = false}) async {
  final p = ItemsProvider(r, now: () => now)..start('u1', isStaff: staff);
  await Future<void>.delayed(Duration.zero);
  return p;
}

void main() {
  test('IP-1 süresi geçen yayın gizlenir', () async {
    final p = await started(FakeItemRepository(active: [
      it('a'),
      it('b', expires: DateTime(2026, 12, 1)),
    ]));
    expect(p.activeItems.map((i) => i.id), ['a']);
  });

  test('IP-2 filtered: tür + kategori + ilçe', () async {
    final p = await started(FakeItemRepository(active: [
      it('a'),
      it('b', type: ItemType.found),
      it('c', cat: 'telefon'),
      it('d', dist: 'yesil'),
    ]));
    expect(p.filtered(ItemType.lost).map((i) => i.id), ['a', 'c', 'd']);
    p.setFilters(category: 'cuzdan');
    expect(p.filtered(ItemType.lost).map((i) => i.id), ['a', 'd']);
    p.setFilters(category: 'cuzdan', district: 'kale');
    expect(p.filtered(ItemType.lost).map((i) => i.id), ['a']);
    expect(p.activeFilterCount, 2);
    p.clearFilters();
    expect(p.activeFilterCount, 0);
  });

  test('IP-3 metin araması: Türkçe İ/ı duyarsız, tüm sözcükler gerekir', () async {
    final p = await started(FakeItemRepository(active: [
      it('a', title: 'Iğdır Mavi Çanta', desc: 'okul çantası'),
      it('b', title: 'Kırmızı çanta', desc: 'spor'),
    ]));
    p.setQuery('ığdır');
    expect(p.filtered(ItemType.lost).map((i) => i.id), ['a']);
    p.setQuery('çanta mavi');
    expect(p.filtered(ItemType.lost).map((i) => i.id), ['a']);
    p.setQuery('çanta kırmızı spor');
    expect(p.filtered(ItemType.lost).map((i) => i.id), ['b']);
    p.setQuery('yok böyle');
    expect(p.filtered(ItemType.lost), isEmpty);
  });

  test('IP-4 kategori/ilçe adı aramaya dahil', () async {
    final p = await started(FakeItemRepository(
        active: [it('a', title: 'Eşya', catName: 'Telefon', distName: 'Darende')]));
    p.setQuery('darende telefon');
    expect(p.filtered(ItemType.lost).length, 1);
  });

  test('IP-5 pendingItems yalnız staff için ve en eski önce', () async {
    final repo = FakeItemRepository(pending: [
      it('yeni', status: ItemStatus.pending, created: DateTime(2026, 12, 15)),
      it('eski', status: ItemStatus.pending, created: DateTime(2026, 12, 1)),
    ]);
    final staff = await started(repo, staff: true);
    expect(staff.pendingItems.map((i) => i.id), ['eski', 'yeni']);
    final normal = await started(repo);
    expect(normal.pendingItems, isEmpty);
  });

  test('IP-6 loading: staff 3, normal 2 akış bekler; stop temizler', () async {
    final gate = Completer<void>();
    final repo = FakeItemRepository()..streamGate = gate;
    final p = ItemsProvider(repo, now: () => now)..start('u1', isStaff: false);
    expect(p.loading, isTrue);
    gate.complete();
    await Future<void>.delayed(Duration.zero);
    expect(p.loading, isFalse);
    p.stop();
    expect(p.activeItems, isEmpty);
    expect(p.loading, isFalse);
  });

  test('IP-7 akış hatası: error dolar, loading kalkar; restart toparlar', () async {
    final repo = FakeItemRepository()..streamError = true;
    final p = await started(repo);
    expect(p.error, isNotNull);
    expect(p.loading, isFalse);
    repo.streamError = false;
    repo.active = [it('a')];
    p.restart();
    await Future<void>.delayed(Duration.zero);
    expect(p.activeItems.length, 1);
    expect(p.error, isNull);
  });

  test('IP-8 aynı kullanıcıyla start tekrarı abonelik açmaz', () async {
    final repo = FakeItemRepository(active: [it('a')]);
    final p = await started(repo);
    p.start('u1', isStaff: false);
    await Future<void>.delayed(Duration.zero);
    expect(p.activeItems.length, 1);
  });

  group('create', () {
    test('IP-9 geçerli taslak: repo doğru çağrılır (anahtar kelime, +60 gün)', () async {
      final repo = FakeItemRepository();
      final p = await started(repo);
      expect(await p.create(draft(), 'u1'), isTrue);
      final (d, uid, kw, exp) = repo.created.single;
      expect(uid, 'u1');
      expect(d.title, 'Siyah cüzdan');
      expect(kw, containsAll(['siyah', 'cüzdan', 'deri']));
      expect(exp, now.add(const Duration(days: 60)));
    });

    test('IP-10 5 bekleyen sınırı', () async {
      final repo = FakeItemRepository(
          mine: [for (var i = 0; i < 5; i++) it('p$i', status: ItemStatus.pending)]);
      final p = await started(repo);
      expect(await p.create(draft(), 'u1'), isFalse);
      expect(p.error, 'En fazla 5 onay bekleyen ilanınız olabilir.');
      expect(repo.created, isEmpty);
    });

    test('IP-10b 4 bekleyen + onaylılar sınırı aşmaz', () async {
      final repo = FakeItemRepository(mine: [
        for (var i = 0; i < 4; i++) it('p$i', status: ItemStatus.pending),
        for (var i = 0; i < 6; i++) it('a$i'),
      ]);
      final p = await started(repo);
      expect(await p.create(draft(), 'u1'), isTrue);
    });

    test('IP-11 kategori/ilçe/başlık/hassas veri/tarih reddedilir', () async {
      final repo = FakeItemRepository();
      final p = await started(repo);
      expect(await p.create(draft(cat: ''), 'u1'), isFalse);
      expect(p.error, 'Kategori seçin.');
      expect(await p.create(draft(dist: ''), 'u1'), isFalse);
      expect(p.error, 'İlçe seçin.');
      expect(await p.create(draft(title: 'a'), 'u1'), isFalse);
      expect(await p.create(draft(desc: 'beni 05321234567 arayın lütfen'), 'u1'), isFalse);
      expect(p.error, contains('telefon'));
      expect(await p.create(draft(date: DateTime(2026, 12, 25)), 'u1'), isFalse);
      expect(repo.created, isEmpty);
    });

    test('IP-12 busy iken ikinci istek yok sayılır', () async {
      final repo = FakeItemRepository()..writeGate = Completer<void>();
      final p = await started(repo);
      final first = p.create(draft(), 'u1');
      expect(p.busy, isTrue);
      expect(await p.create(draft(title: 'İkinci'), 'u1'), isFalse);
      repo.writeGate!.complete();
      expect(await first, isTrue);
      expect(repo.created.length, 1);
      expect(p.busy, isFalse);
    });

    test('IP-13 permission-denied yetki mesajı', () async {
      final repo = FakeItemRepository()
        ..writeError = FirebaseException(plugin: 'x', code: 'permission-denied');
      final p = await started(repo);
      expect(await p.create(draft(), 'u1'), isFalse);
      expect(p.error, 'Bu işlem için yetkiniz yok.');
    });
  });

  test('IP-14 update/close/delete repo\'ya iletilir', () async {
    final repo = FakeItemRepository();
    final p = await started(repo);
    expect(await p.update('a', draft()), isTrue);
    expect(repo.updated.single.$1, 'a');
    expect(await p.close('a'), isTrue);
    expect(await p.delete('a'), isTrue);
    expect(repo.closed, ['a']);
    expect(repo.deleted, ['a']);
  });

  test('IP-15 approve: gözden geçiren ve +60 gün; reject: kırpılmış gerekçe', () async {
    final repo = FakeItemRepository();
    final p = await started(repo, staff: true);
    expect(await p.approve('a', 'mod1'), isTrue);
    expect(repo.approved.single.$2, 'mod1');
    expect(repo.approved.single.$3, now.add(const Duration(days: 60)));
    expect(await p.reject('b', 'mod1', '  Açıklama   eksik  '), isTrue);
    expect(repo.rejected.single, ('b', 'mod1', 'Açıklama eksik'));
  });

  test('IP-16 kısa ret gerekçesi reddedilir, repo çağrılmaz', () async {
    final repo = FakeItemRepository();
    final p = await started(repo, staff: true);
    expect(await p.reject('b', 'mod1', 'ab'), isFalse);
    expect(p.error, isNotNull);
    expect(repo.rejected, isEmpty);
  });

  test('IP-17 byId üç listede arar', () async {
    final p = await started(
        FakeItemRepository(
            active: [it('a')], mine: [it('m')], pending: [it('p', status: ItemStatus.pending)]),
        staff: true);
    expect(p.byId('a'), isNotNull);
    expect(p.byId('m'), isNotNull);
    expect(p.byId('p'), isNotNull);
    expect(p.byId('yok'), isNull);
  });
}

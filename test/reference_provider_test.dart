import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/reference_models.dart';
import 'package:mobil_ders_projesi/providers/reference_provider.dart';

import 'helpers/fake_reference_repository.dart';

ItemCategory cat(String id, String n, int o, {bool on = true}) =>
    ItemCategory(id: id, name: n, icon: 'other', order: o, isActive: on);

Future<ReferenceProvider> started(FakeReferenceRepository r) async {
  final p = ReferenceProvider(r)..start();
  await Future<void>.delayed(Duration.zero);
  return p;
}

void main() {
  test('P-1 start: listeler dolar ve sıralanır', () async {
    final r = FakeReferenceRepository(
      categories: [cat('b', 'Çanta', 2), cat('a', 'Anahtar', 2), cat('c', 'Cüzdan', 1)],
      districts: const [
        District(id: '1', name: 'Şiran', isActive: true),
        District(id: '2', name: 'Çam', isActive: true),
        District(id: '3', name: 'Ağaç', isActive: true),
      ],
    );
    final p = await started(r);
    expect(p.categories.map((c) => c.name), ['Cüzdan', 'Anahtar', 'Çanta']);
    expect(p.districts.map((d) => d.name), ['Ağaç', 'Çam', 'Şiran']);
    expect(p.loading, isFalse);
  });

  test('P-2 loading dört akış gelene dek true', () {
    final p = ReferenceProvider(FakeReferenceRepository())..start();
    expect(p.loading, isTrue);
  });

  test('P-3 akış hatası error doldurur, loading kalkar', () async {
    final p = await started(FakeReferenceRepository()..streamError = true);
    expect(p.error, isNotNull);
    expect(p.loading, isFalse);
  });

  test('P-4 stop listeleri boşaltır', () async {
    final p = await started(FakeReferenceRepository(categories: [cat('a', 'A1', 1)]));
    expect(p.categories, isNotEmpty);
    p.stop();
    expect(p.categories, isEmpty);
    expect(p.loading, isFalse);
  });

  test('P-5 neighborhoodsOf ilçe ve aktiflik filtreler', () async {
    final p = await started(FakeReferenceRepository(neighborhoods: const [
      Neighborhood(id: '1', name: 'A1', districtId: 'x', isActive: true),
      Neighborhood(id: '2', name: 'B1', districtId: 'x', isActive: false),
      Neighborhood(id: '3', name: 'C1', districtId: 'y', isActive: true),
    ]));
    expect(p.neighborhoodsOf('x').map((n) => n.id), ['1']);
    expect(p.neighborhoodsOf('x', onlyActive: false).length, 2);
  });

  test('P-6 aynı ad reddedilir (Türkçe büyük/küçük harf dahil)', () async {
    final r = FakeReferenceRepository(
        districts: const [District(id: 'k', name: 'Kale', isActive: true)]);
    final p = await started(r);
    expect(await p.saveDistrict(const District(name: ' KALE ', isActive: true)), isFalse);
    expect(p.error, 'Bu ad zaten kayıtlı.');
    expect(r.saved, isEmpty);

    final r2 = FakeReferenceRepository(
        districts: const [District(id: 'i', name: 'Iğdır', isActive: true)]);
    final p2 = await started(r2);
    expect(await p2.saveDistrict(const District(name: 'ığdır', isActive: true)), isFalse);
  });

  test('P-6b mahallede farklı ilçede aynı ad kabul edilir', () async {
    final r = FakeReferenceRepository(neighborhoods: const [
      Neighborhood(id: '1', name: 'Cumhuriyet', districtId: 'x', isActive: true),
    ]);
    final p = await started(r);
    expect(
        await p.saveNeighborhood(const Neighborhood(
            name: 'Cumhuriyet', districtId: 'y', isActive: true)),
        isTrue);
    expect(
        await p.saveNeighborhood(const Neighborhood(
            name: 'cumhuriyet', districtId: 'x', isActive: true)),
        isFalse);
  });

  test('P-7 düzenlemede kendi adı çakışma sayılmaz', () async {
    final r = FakeReferenceRepository(
        districts: const [District(id: 'k', name: 'Kale', isActive: true)]);
    final p = await started(r);
    expect(await p.saveDistrict(const District(id: 'k', name: 'Kale', isActive: false)), isTrue);
    expect(r.saved.length, 1);
  });

  test('P-8 busy iken ikinci kayıt yok sayılır', () async {
    final r = FakeReferenceRepository()..saveGate = Completer<void>();
    final p = await started(r);
    final first = p.saveDistrict(const District(name: 'Arguvan', isActive: true));
    expect(p.busy, isTrue);
    expect(await p.saveDistrict(const District(name: 'Darende', isActive: true)), isFalse);
    r.saveGate!.complete();
    expect(await first, isTrue);
    expect(r.saved.length, 1);
    expect(p.busy, isFalse);
  });

  test('P-9 permission-denied yetki mesajı verir', () async {
    final r = FakeReferenceRepository()
      ..saveError = FirebaseException(plugin: 'x', code: 'permission-denied');
    final p = await started(r);
    expect(await p.saveDistrict(const District(name: 'Arguvan', isActive: true)), isFalse);
    expect(p.error, 'Bu işlem için yetkiniz yok.');
    expect(p.busy, isFalse);
  });

  test('P-10 seedDefaults sayıyı döndürür; hatada null', () async {
    final r = FakeReferenceRepository()..seedResult = 22;
    final p = await started(r);
    expect(await p.seedDefaults(), 22);
    r.saveError = Exception('x');
    expect(await p.seedDefaults(), isNull);
    expect(p.error, isNotNull);
  });

  test('P-11 districtName/categoryName bulunamazsa —', () async {
    final p = await started(FakeReferenceRepository(
        districts: const [District(id: 'k', name: 'Kale', isActive: true)]));
    expect(p.districtName('k'), 'Kale');
    expect(p.districtName('yok'), '—');
    expect(p.categoryName('yok'), '—');
  });
}

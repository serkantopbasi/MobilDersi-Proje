import 'dart:async';

import 'package:mobil_ders_projesi/models/reference_models.dart';
import 'package:mobil_ders_projesi/repositories/reference_repository.dart';

/// Firebase gerektirmeyen sahte repository. Çağrıları kaydeder.
class FakeReferenceRepository implements ReferenceRepository {
  FakeReferenceRepository({
    this.categories = const [],
    this.districts = const [],
    this.neighborhoods = const [],
    this.points = const [],
  });

  List<ItemCategory> categories;
  List<District> districts;
  List<Neighborhood> neighborhoods;
  List<DropOffPoint> points;

  /// true ise tüm akışlar hata verir.
  bool streamError = false;

  /// Doluysa her kayıt bu hatayı fırlatır.
  Object? saveError;

  /// Doluysa kayıtlar bu tamamlayıcı bitene kadar bekler (busy testi).
  Completer<void>? saveGate;

  /// Doluysa akışlar bu tamamlayıcı bitene kadar ilk veriyi vermez (yükleniyor testi).
  Completer<void>? streamGate;

  int seedResult = 0;
  final saved = <Object>[];
  int seedCalls = 0;

  Stream<List<T>> _stream<T>(List<T> Function() cur) {
    if (streamError) return Stream.error(Exception('x'));
    if (streamGate != null) {
      return Stream.fromFuture(streamGate!.future.then((_) => cur()));
    }
    return Stream.multi((c) => c.add(cur()));
  }

  @override
  Stream<List<ItemCategory>> watchCategories() => _stream(() => categories);
  @override
  Stream<List<District>> watchDistricts() => _stream(() => districts);
  @override
  Stream<List<Neighborhood>> watchNeighborhoods() => _stream(() => neighborhoods);
  @override
  Stream<List<DropOffPoint>> watchDropOffPoints() => _stream(() => points);

  Future<void> _save(Object o) async {
    if (saveGate != null) await saveGate!.future;
    if (saveError != null) throw saveError!;
    saved.add(o);
  }

  @override
  Future<void> saveCategory(ItemCategory c) => _save(c);
  @override
  Future<void> saveDistrict(District d) => _save(d);
  @override
  Future<void> saveNeighborhood(Neighborhood n) => _save(n);
  @override
  Future<void> saveDropOffPoint(DropOffPoint p) => _save(p);

  @override
  Future<int> seedDefaults() async {
    seedCalls++;
    if (saveError != null) throw saveError!;
    return seedResult;
  }
}

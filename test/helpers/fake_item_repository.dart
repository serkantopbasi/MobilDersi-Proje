import 'dart:async';

import 'package:mobil_ders_projesi/models/item.dart';
import 'package:mobil_ders_projesi/repositories/item_repository.dart';

/// Firebase gerektirmeyen sahte ilan repository'si. Çağrıları kaydeder.
class FakeItemRepository implements ItemRepository {
  FakeItemRepository({
    this.active = const [],
    this.mine = const [],
    this.pending = const [],
    this.underReview = const [],
  });

  List<Item> active;
  List<Item> mine;
  List<Item> pending;
  List<Item> underReview;

  bool streamError = false;
  Object? writeError;
  Completer<void>? writeGate;
  Completer<void>? streamGate;

  final created = <(ItemDraft, String, List<String>, DateTime)>[];
  final updated = <(String, ItemDraft, List<String>)>[];
  final closed = <String>[];
  final deleted = <String>[];
  final approved = <(String, String, DateTime)>[];
  final rejected = <(String, String, String)>[];
  final removed = <(String, String, String)>[];

  @override
  Future<void> remove(String id, String reviewerUid, String reason) async {
    await _w();
    removed.add((id, reviewerUid, reason));
  }

  Stream<List<Item>> _s(List<Item> Function() cur) {
    if (streamError) return Stream.error(Exception('x'));
    if (streamGate != null) {
      return Stream.fromFuture(streamGate!.future.then((_) => cur()));
    }
    return Stream.multi((c) => c.add(cur()));
  }

  Future<void> _w() async {
    if (writeGate != null) await writeGate!.future;
    if (writeError != null) throw writeError!;
  }

  @override
  Stream<List<Item>> watchActive(ItemType type, {int? limit}) {
    activeLimits.add((type, limit));
    return _s(() {
      final all = [
        for (final i in active)
          if (i.type == type) i,
      ];
      return limit == null ? all : all.take(limit).toList();
    });
  }

  final activeLimits = <(ItemType, int?)>[];

  @override
  Future<int> countActive(ItemType type) async => active
      .where((i) => i.type == type && !i.isExpired(DateTime.now()))
      .length;

  @override
  Future<List<Item>> fetchActive() async => active;

  @override
  Stream<Item?> watchItem(String id) => _s(() => active).map(
    (_) => [...active, ...mine, ...pending, ...underReview]
        .where((i) => i.id == id)
        .firstOrNull,
  );
  @override
  Stream<List<Item>> watchMine(String uid) => _s(() => mine);
  @override
  Stream<List<Item>> watchUnderReview() => _s(() => underReview);
  @override
  Stream<List<Item>> watchPending() => _s(() => pending);

  @override
  Future<String> create(ItemDraft d, String uid,
      {required List<String> keywords, required DateTime expiresAt}) async {
    await _w();
    created.add((d, uid, keywords, expiresAt));
    return 'new${created.length}';
  }

  @override
  Future<void> update(String id, ItemDraft d,
      {required List<String> keywords, required DateTime expiresAt}) async {
    await _w();
    updated.add((id, d, keywords));
  }

  @override
  Future<void> close(String id) async {
    await _w();
    closed.add(id);
  }

  final renewed = <String>[];

  @override
  Future<void> renew(String id) async {
    await _w();
    renewed.add(id);
  }

  @override
  Future<void> delete(String id) async {
    await _w();
    deleted.add(id);
  }

  @override
  Future<void> approve(String id, String reviewerUid, DateTime expiresAt) async {
    await _w();
    approved.add((id, reviewerUid, expiresAt));
  }

  @override
  Future<void> reject(String id, String reviewerUid, String reason) async {
    await _w();
    rejected.add((id, reviewerUid, reason));
  }
}

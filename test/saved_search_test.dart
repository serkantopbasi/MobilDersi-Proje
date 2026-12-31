import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/models/app_notification.dart';
import 'package:mobil_ders_projesi/models/item.dart';
import 'package:mobil_ders_projesi/models/saved_search.dart';
import 'package:mobil_ders_projesi/providers/saved_search_provider.dart';
import 'package:mobil_ders_projesi/repositories/saved_search_repository.dart';

import 'helpers/pump_app.dart';

class _Repo implements SavedSearchRepository {
  final saved = <List<SavedSearch>>[];

  @override
  Stream<List<SavedSearch>> watch(String uid) => const Stream.empty();

  @override
  Future<void> save(String uid, List<SavedSearch> entries) async =>
      saved.add(entries);
}

SavedSearch _search({String? district, DateTime? at}) => SavedSearch(
  type: ItemType.found,
  districtId: district,
  createdAt: at ?? DateTime(2000),
);

void main() {
  final item = testItem(
    id: 'i1',
    type: ItemType.found,
    status: ItemStatus.active,
    createdBy: 'other',
  );

  List<AppNotification> build(SavedSearch s, {String uid = 'me'}) =>
      buildNotifications(uid: uid, searches: [s], activeItems: [item]);

  test('KA-T1 uyan ilan bildirim olur; kendi ilanım olmaz', () {
    expect(build(_search()).single.kind, NotificationKind.savedSearch);
    expect(build(_search(), uid: 'other'), isEmpty);
  });

  test('KA-T2 uymayan ilçe ve sonradan kaydedilen arama bildirmez', () {
    expect(build(_search(district: 'yok')), isEmpty);
    expect(build(_search(at: DateTime(2100))), isEmpty);
  });

  test('KA-T3 en çok 5 arama ve tekrar kaydedilmez', () async {
    final repo = _Repo();
    final p = SavedSearchProvider(repo)..start('me');
    expect(await p.add(_search()), isNull);
    p.entries = [_search()];
    expect(await p.add(_search()), 'Bu arama zaten kayıtlı.');
    p.entries = [for (var i = 0; i < 5; i++) _search(district: '$i')];
    expect(await p.add(_search(district: 'x')), startsWith('En çok 5'));
    expect(repo.saved.length, 1);
    p.dispose();
  });

  test('KA-T4 bozuk kayıt atlanır', () {
    expect(SavedSearch.fromMap({'type': 'x'}), isNull);
    expect(SavedSearch.fromMap(_search().toMap())?.type, ItemType.found);
  });
}

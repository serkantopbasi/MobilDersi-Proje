import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/core/geo.dart';
import 'package:mobil_ders_projesi/models/claim_models.dart';
import 'package:mobil_ders_projesi/models/live_location.dart';
import 'package:mobil_ders_projesi/providers/live_share_provider.dart';
import 'package:mobil_ders_projesi/providers/location_provider.dart';
import 'package:mobil_ders_projesi/services/location_service.dart';

import 'helpers/fake_location.dart';
import 'helpers/pump_app.dart';

const fix1 = GeoFix(GeoPos(38.3552, 38.3095), 10);

void main() {
  group('LocationProvider', () {
    test('LP-1 başarı: konum tutulur, mesafe hesaplanır', () async {
      final svc = FakeLocationService(fix: fix1);
      final p = LocationProvider(svc);
      expect(p.distanceTo(const GeoPos(38.3562, 38.3095)), isNull);
      expect(await p.locate(), isTrue);
      expect(p.lastFix, fix1);
      expect(p.failureMessage, isNull);
      expect(p.distanceTo(const GeoPos(38.3562, 38.3095)), closeTo(111, 2));
      expect(p.distanceTo(null), isNull);
    });

    test('LP-2 her hata için Türkçe mesaj; kalıcı red ayara yönlendirir', () async {
      const msgs = {
        LocationFailure.serviceDisabled: 'Konum servisi kapalı. Cihaz ayarlarından açın.',
        LocationFailure.denied: 'Konum izni verilmedi.',
        LocationFailure.deniedForever: 'Konum izni kapalı. Ayarlardan izin verin.',
        LocationFailure.timeout: 'Konum alınamadı. Açık alanda tekrar deneyin.',
        LocationFailure.unknown: 'Konum alınamadı.',
      };
      for (final e in msgs.entries) {
        final p = LocationProvider(FakeLocationService(failure: e.key));
        expect(await p.locate(), isFalse);
        expect(p.failureMessage, e.value);
        expect(p.lastFix, isNull);
        expect(p.needsSettings, e.key == LocationFailure.deniedForever);
      }
    });

    test('LP-3 meşgulken ikinci çağrı yok sayılır; clear temizler', () async {
      final svc = FakeLocationService(fix: fix1)..gate = Completer<void>();
      final p = LocationProvider(svc);
      final first = p.locate();
      expect(p.locating, isTrue);
      expect(await p.locate(), isFalse);
      svc.gate!.complete();
      expect(await first, isTrue);
      expect(svc.currentCalls, 1);
      p.clear();
      expect(p.lastFix, isNull);
    });
  });

  group('LiveShareProvider', () {
    final t0 = DateTime(2026, 12, 21, 12);
    late DateTime clock;
    late FakeLiveLocationRepository repo;
    late FakeLocationService svc;
    late LiveShareProvider live;

    Handover scheduled() => testHandover(status: HandoverStatus.scheduled);

    setUp(() {
      clock = t0;
      repo = FakeLiveLocationRepository();
      svc = FakeLocationService(fix: fix1);
      live = LiveShareProvider(repo, svc, now: () => clock);
    });

    test('LS-1 başlat: ilk konum yazılır, süre ≤ 60 dk, akış dinlenir', () async {
      live.bind('i1_u2', 'u1', 'u2');
      expect(repo.watched.single, ('i1_u2', 'u2'));
      expect(await live.startSharing(scheduled()), isTrue);
      expect(live.sharing, isTrue);
      final (hid, uid, fix, exp) = repo.started.single;
      expect((hid, uid, fix), ('i1_u2', 'u1', fix1));
      expect(exp.isAfter(t0), isTrue);
      expect(exp.difference(t0).inMinutes, lessThanOrEqualTo(60));
      expect(svc.watching, isTrue);
      expect(live.remainingMinutes, inInclusiveRange(58, 60));
    });

    test('LS-2 katılımcı olmayan ve planlı olmayan teslim reddedilir', () async {
      live.bind('i1_u2', 'x9', 'u2');
      expect(await live.startSharing(scheduled()), isFalse);
      expect(live.error, 'Bu işlem için yetkiniz yok.');
      expect(repo.started, isEmpty);

      final l2 = LiveShareProvider(repo, svc, now: () => clock)..bind('i1_u2', 'u1', 'u2');
      expect(await l2.startSharing(testHandover(status: HandoverStatus.planning)), isFalse);
      expect(l2.error, 'Paylaşım başlatılamadı; teslim planlı olmalı.');
      expect(repo.started, isEmpty);
    });

    test('LS-3 izin hatası çevrilir, yazma olmaz', () async {
      svc.failure = LocationFailure.denied;
      live.bind('i1_u2', 'u1', 'u2');
      expect(await live.startSharing(scheduled()), isFalse);
      expect(live.error, 'Konum izni verilmedi.');
      expect(live.sharing, isFalse);
      expect(repo.started, isEmpty);
    });

    test('LS-4 yazma 10 sn ile kısıtlanır', () async {
      live.bind('i1_u2', 'u1', 'u2');
      await live.startSharing(scheduled());
      Future<void> emitAt(int sec) async {
        clock = t0.add(Duration(seconds: sec));
        svc.emit(const GeoFix(GeoPos(38.36, 38.31), 5));
        await Future<void>.delayed(Duration.zero);
      }

      await emitAt(3);
      expect(repo.pushed, isEmpty);
      await emitAt(10);
      expect(repo.pushed.length, 1);
      await emitAt(14);
      expect(repo.pushed.length, 1);
      await emitAt(21);
      expect(repo.pushed.length, 2);
    });

    test('LS-5 durdur belgeyi siler ve akışı keser', () async {
      live.bind('i1_u2', 'u1', 'u2');
      await live.startSharing(scheduled());
      await live.stopSharing();
      expect(live.sharing, isFalse);
      expect(repo.stopped.single, ('i1_u2', 'u1'));
      expect(svc.watching, isFalse);
      await live.stopSharing(); // ikinci çağrı ek yazma yapmaz
      expect(repo.stopped.length, 1);
    });

    test('LS-6 süre dolunca kendiliğinden durur', () {
      fakeAsync((fa) {
        live.bind('i1_u2', 'u1', 'u2');
        live.startSharing(scheduled());
        fa.flushMicrotasks();
        expect(live.sharing, isTrue);
        fa.elapse(const Duration(minutes: 61));
        expect(live.sharing, isFalse);
        expect(repo.stopped.length, 1);
      });
    });

    test('LS-7 unbind paylaşımı durdurur ve temizler', () async {
      live.bind('i1_u2', 'u1', 'u2');
      await live.startSharing(scheduled());
      live.unbind();
      await Future<void>.delayed(Duration.zero);
      expect(live.sharing, isFalse);
      expect(repo.stopped.length, 1);
      expect(live.peer, isNull);
    });

    test('LS-8 karşı taraf: görünür, eski ve süresi dolmuş durumlar', () async {
      live.bind('i1_u2', 'u1', 'u2');
      LiveLocation peer({required DateTime updated, required DateTime expires}) => LiveLocation(
          uid: 'u2',
          pos: const GeoPos(38.3, 38.3),
          accuracy: 5,
          startedAt: t0,
          expiresAt: expires,
          updatedAt: updated);
      expect(live.peerVisible(), isFalse);
      repo.emitPeer(peer(updated: t0, expires: t0.add(const Duration(minutes: 60))));
      await Future<void>.delayed(Duration.zero);
      expect(live.peerVisible(), isTrue);
      clock = t0.add(const Duration(minutes: 5));
      expect(live.peer!.isStale(clock), isTrue);
      clock = t0.add(const Duration(minutes: 61));
      expect(live.peerVisible(), isFalse);
    });

    test('LS-9 yazma hatası kullanıcıya iletilir', () async {
      repo.writeError = Exception('izin yok');
      live.bind('i1_u2', 'u1', 'u2');
      expect(await live.startSharing(scheduled()), isFalse);
      expect(live.error, isNotNull);
      expect(live.sharing, isFalse);
    });
  });
}


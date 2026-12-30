import 'dart:async';

import 'package:mobil_ders_projesi/core/geo.dart';
import 'package:mobil_ders_projesi/models/live_location.dart';
import 'package:mobil_ders_projesi/repositories/live_location_repository.dart';
import 'package:mobil_ders_projesi/services/location_service.dart';

/// Cihaz sensörü gerektirmeyen sahte konum servisi.
class FakeLocationService implements LocationService {
  FakeLocationService({this.fix, this.failure});

  GeoFix? fix;
  LocationFailure? failure;
  bool mapsOk = true;
  Completer<void>? gate;

  int currentCalls = 0;
  final opened = <GeoPos>[];
  int settingsOpened = 0;

  final _controller = StreamController<GeoFix>.broadcast();
  void emit(GeoFix f) => _controller.add(f);
  void emitError() => _controller.addError(Exception('x'));
  bool get watching => _controller.hasListener;

  @override
  Future<LocationResult> current() async {
    currentCalls++;
    if (gate != null) await gate!.future;
    if (failure != null) return LocationResult.fail(failure!);
    return LocationResult.ok(fix ?? const GeoFix(GeoPos(38.3552, 38.3095), 12));
  }

  @override
  Stream<GeoFix> watch({int distanceFilterMeters = 15}) => _controller.stream;

  @override
  Future<bool> openMaps(GeoPos p) async {
    opened.add(p);
    return mapsOk;
  }

  @override
  Future<void> openSettings() async => settingsOpened++;
}

class FakeLiveLocationRepository implements LiveLocationRepository {
  FakeLiveLocationRepository();

  final peerController = StreamController<LiveLocation?>.broadcast();
  Object? writeError;

  final started = <(String, String, GeoFix, DateTime)>[];
  final pushed = <(String, String, GeoFix)>[];
  final stopped = <(String, String)>[];
  final watched = <(String, String)>[];
  final purged = <(String, String)>[];

  @override
  Future<void> purge(String hid, String uid) async => purged.add((hid, uid));

  void emitPeer(LiveLocation? l) => peerController.add(l);

  @override
  Stream<LiveLocation?> watchPeer(String handoverId, String peerUid) {
    watched.add((handoverId, peerUid));
    return peerController.stream;
  }

  @override
  Future<void> start(String hid, String uid, GeoFix fix, DateTime expiresAt) async {
    if (writeError != null) throw writeError!;
    started.add((hid, uid, fix, expiresAt));
  }

  @override
  Future<void> push(String hid, String uid, GeoFix fix) async {
    if (writeError != null) throw writeError!;
    pushed.add((hid, uid, fix));
  }

  @override
  Future<void> stop(String hid, String uid) async {
    if (writeError != null) throw writeError!;
    stopped.add((hid, uid));
  }
}

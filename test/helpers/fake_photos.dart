import 'dart:typed_data';

import 'package:mobil_ders_projesi/models/item_photo.dart';
import 'package:mobil_ders_projesi/repositories/photo_repository.dart';
import 'package:mobil_ders_projesi/services/photo_picker.dart';

/// Gerçek (küçük) 1×1 PNG: Image.memory çözebilsin diye.
final Uint8List tinyPng = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44,
  0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, 0x08, 0x06, 0x00, 0x00, 0x00, 0x1F,
  0x15, 0xC4, 0x89, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0xF8,
  0xFF, 0xFF, 0x3F, 0x00, 0x05, 0xFE, 0x02, 0xFE, 0xA7, 0x35, 0x81, 0x84, 0x00, 0x00, 0x00,
  0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

class FakePhotoPicker implements PhotoPicker {
  FakePhotoPicker({this.failure});

  PhotoFailure? failure;
  final picked = <PhotoSource>[];
  int settingsOpened = 0;

  @override
  Future<PickedPhoto> pick(PhotoSource s) async {
    picked.add(s);
    if (failure != null) return PickedPhoto.fail(failure!);
    return PickedPhoto.ok(tinyPng);
  }

  @override
  Future<void> openSettings() async => settingsOpened++;
}

class FakePhotoRepository implements PhotoRepository {
  FakePhotoRepository({this.stored = const []});

  List<ItemPhoto> stored;
  Object? writeError;
  final saves = <({String itemId, String uid, List<PhotoSlot> photos, int previous})>[];
  final loads = <(String, int)>[];

  @override
  Future<List<ItemPhoto>> load(String itemId, int count) async {
    loads.add((itemId, count));
    return stored;
  }

  @override
  Future<void> save(String itemId, String uid, List<PhotoSlot> photos, int previousCount) async {
    if (writeError != null) throw writeError!;
    saves.add((itemId: itemId, uid: uid, photos: photos, previous: previousCount));
  }
}

ItemPhoto testPhoto(int order, {String itemId = 'i1'}) => ItemPhoto(
    id: '${itemId}_$order', itemId: itemId, order: order, bytes: tinyPng, createdBy: 'u1');

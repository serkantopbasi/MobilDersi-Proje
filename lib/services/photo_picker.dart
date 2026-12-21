import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart' show Geolocator;
import 'package:image_picker/image_picker.dart';

import '../core/photo_compress.dart';

enum PhotoSource { camera, gallery }

enum PhotoFailure { denied, deniedForever, cancelled, invalid, tooLarge, unknown }

class PickedPhoto {
  const PickedPhoto.ok(Uint8List this.bytes) : failure = null;
  const PickedPhoto.fail(PhotoFailure this.failure) : bytes = null;

  final Uint8List? bytes;
  final PhotoFailure? failure;

  bool get ok => bytes != null;
}

/// Ekranlar kameraya/galeriye doğrudan erişmez; bu arayüzü kullanır (testte sahtesi).
abstract class PhotoPicker {
  Future<PickedPhoto> pick(PhotoSource source);

  /// Kalıcı izin reddinde cihaz ayarlarını açar.
  Future<void> openSettings();
}

class ImagePickerPhotoPicker implements PhotoPicker {
  ImagePickerPhotoPicker({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<PickedPhoto> pick(PhotoSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source == PhotoSource.camera ? ImageSource.camera : ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (file == null) return const PickedPhoto.fail(PhotoFailure.cancelled);
      final raw = await file.readAsBytes();
      final small = await shrinkPhotoAsync(raw);
      if (small == null) {
        return const PickedPhoto.fail(PhotoFailure.tooLarge);
      }
      return PickedPhoto.ok(small);
    } on PlatformException catch (e) {
      final c = e.code;
      if (c == 'camera_access_denied' || c == 'photo_access_denied') {
        return const PickedPhoto.fail(PhotoFailure.denied);
      }
      if (c.endsWith('_restricted') || c == 'camera_access_restricted') {
        return const PickedPhoto.fail(PhotoFailure.deniedForever);
      }
      return const PickedPhoto.fail(PhotoFailure.unknown);
    } catch (_) {
      return const PickedPhoto.fail(PhotoFailure.unknown);
    }
  }

  @override
  Future<void> openSettings() async {
    // Uygulama ayarları sayfası (geolocator zaten bağımlılık; ek paket yok).
    await Geolocator.openAppSettings();
  }
}

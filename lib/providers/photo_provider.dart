import 'package:flutter/foundation.dart';

import '../core/data_errors.dart';
import '../core/photo_compress.dart';
import '../models/item_photo.dart';
import '../repositories/photo_repository.dart';
import '../services/photo_picker.dart';

/// Formdaki fotoğraf taslağı (en çok [maxPhotos]).
class PhotoDraft extends ChangeNotifier {
  PhotoDraft([List<ItemPhoto> existing = const []])
      : _initial = [for (final p in existing) p.order],
        items = [
          for (final p in existing) PhotoSlot(p.bytes, originalOrder: p.order),
        ];

  final List<int> _initial;
  final List<PhotoSlot> items;

  int get previousCount => _initial.length;
  bool get canAdd => items.length < maxPhotos;

  /// Kayıtlı durumdan farklı mı (sıra/içerik)?
  bool get changed {
    if (items.length != _initial.length) return true;
    for (var i = 0; i < items.length; i++) {
      if (items[i].originalOrder != i) return true;
    }
    return false;
  }

  bool add(Uint8List bytes) {
    if (!canAdd) return false;
    items.add(PhotoSlot(bytes));
    notifyListeners();
    return true;
  }

  void removeAt(int i) {
    items.removeAt(i);
    notifyListeners();
  }
}

class PhotoProvider extends ChangeNotifier {
  PhotoProvider(this._repo, this.picker);

  final PhotoRepository _repo;
  final PhotoPicker picker;

  bool busy = false;
  String? error;

  static String? messageFor(PhotoFailure? f) => switch (f) {
        null || PhotoFailure.cancelled => null,
        PhotoFailure.denied => 'Kamera/galeri izni verilmedi.',
        PhotoFailure.deniedForever => 'İzin kapalı. Ayarlardan izin verin.',
        PhotoFailure.invalid => 'Bu dosya bir fotoğraf değil.',
        PhotoFailure.tooLarge => 'Fotoğraf çok büyük; farklı bir fotoğraf deneyin.',
        PhotoFailure.unknown => 'Fotoğraf alınamadı.',
      };

  /// Kamera/galeriden seçer ve [draft]'a ekler. Hata mesajını [error]'a yazar.
  Future<bool> pickInto(PhotoDraft draft, PhotoSource source) async {
    if (busy || !draft.canAdd) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      final r = await picker.pick(source);
      if (r.ok) return draft.add(r.bytes!);
      error = messageFor(r.failure);
      return false;
    } catch (_) {
      error = messageFor(PhotoFailure.unknown);
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<List<ItemPhoto>> load(String itemId, int count) async {
    if (count <= 0) return const [];
    return _repo.load(itemId, count);
  }

  Future<bool> save(String itemId, String uid, PhotoDraft draft) async {
    if (busy) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await _repo.save(itemId, uid, draft.items, draft.previousCount);
      return true;
    } catch (e) {
      error = dataErrorMessage(e);
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  void clearError() {
    if (error != null) {
      error = null;
      notifyListeners();
    }
  }
}

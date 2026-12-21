import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

// Fotoğraf çekirdeği (docs/prompts/photos.md §2).

const maxPhotos = 3;
const photoMaxBytes = 300 * 1024;
const photoMaxEdge = 1280;

/// Yeniden kodlama EXIF'i (GPS dahil) siler. Çözümlenemezse veya sınıra
/// inmezse `null` döner.
Uint8List? shrinkPhoto(Uint8List input) {
  img.Image? decoded;
  try {
    decoded = img.decodeImage(input);
  } catch (_) {
    return null;
  }
  if (decoded == null || decoded.width == 0 || decoded.height == 0) return null;
  // Yönlendirme bilgisini piksellere uygula; sonra EXIF zaten atılır.
  final base = img.bakeOrientation(decoded);
  for (final edge in const [photoMaxEdge, 960, 720]) {
    var work = base;
    final longest = math.max(work.width, work.height);
    if (longest > edge) {
      work = work.width >= work.height
          ? img.copyResize(work, width: edge)
          : img.copyResize(work, height: edge);
    }
    // Konum (GPS) dahil tüm EXIF bilgisi açıkça silinir; kodlayıcı bunu kendiliğinden yapmaz.
    work.exif = img.ExifData();
    for (final q in const [80, 70, 60, 50, 40]) {
      final out = Uint8List.fromList(img.encodeJpg(work, quality: q));
      if (out.length <= photoMaxBytes) return out;
    }
  }
  return null;
}

Future<Uint8List?> shrinkPhotoAsync(Uint8List input) =>
    compute(shrinkPhoto, input);

/// Kayıt planı: hangi yuvalar yazılır, hangileri silinir.
class PhotoWritePlan {
  const PhotoWritePlan({required this.writes, required this.deletes});

  /// Yazılacak yuva numaraları (yeni veya yeri değişen fotoğraflar).
  final List<int> writes;

  /// Silinecek (artık kullanılmayan) yuva numaraları.
  final List<int> deletes;
}

/// [photos]: son sıra; her biri daha önce kayıtlı yuvasını (varsa) taşır.
PhotoWritePlan planPhotoWrites(List<int?> originalOrders, int previousCount) {
  final writes = <int>[
    for (var i = 0; i < originalOrders.length; i++)
      if (originalOrders[i] != i) i,
  ];
  final deletes = <int>[
    for (var i = originalOrders.length; i < previousCount; i++) i,
  ];
  return PhotoWritePlan(writes: writes, deletes: deletes);
}

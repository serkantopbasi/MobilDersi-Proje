import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:mobil_ders_projesi/core/photo_compress.dart';
import 'package:mobil_ders_projesi/models/item_photo.dart';
import 'package:mobil_ders_projesi/providers/photo_provider.dart';
import 'package:mobil_ders_projesi/services/photo_picker.dart';

import 'helpers/fake_photos.dart';

/// Gürültülü (sıkıştırması zor) görüntü.
Uint8List noisy(int w, int h) {
  final r = math.Random(1);
  final im = img.Image(width: w, height: h);
  for (final p in im) {
    p.setRgb(r.nextInt(256), r.nextInt(256), r.nextInt(256));
  }
  return Uint8List.fromList(img.encodeJpg(im, quality: 95));
}

void main() {
  group('Fotoğraf çekirdeği', () {
    test('PH-1 büyük görüntü ≤ 300 KB ve uzun kenar ≤ 1280', () {
      final input = noisy(2400, 1600);
      expect(input.length, greaterThan(photoMaxBytes));
      final out = shrinkPhoto(input)!;
      expect(out.length, lessThanOrEqualTo(photoMaxBytes));
      final d = img.decodeJpg(out)!;
      expect(math.max(d.width, d.height), lessThanOrEqualTo(photoMaxEdge));
      expect(d.width / d.height, closeTo(1.5, 0.05)); // oran korunur
    });

    test('PH-2 küçük görüntüde boyut korunur', () {
      final im = img.Image(width: 200, height: 100);
      img.fill(im, color: img.ColorRgb8(10, 120, 130));
      final out = shrinkPhoto(Uint8List.fromList(img.encodePng(im)))!;
      final d = img.decodeJpg(out)!;
      expect((d.width, d.height), (200, 100));
    });

    test('PH-3 bozuk veri null döner, çökmez', () {
      expect(shrinkPhoto(Uint8List.fromList([1, 2, 3, 4])), isNull);
      expect(shrinkPhoto(Uint8List(0)), isNull);
    });

    test('PH-4 çıktı geçerli JPEG ve EXIF taşımaz', () {
      final im = img.Image(width: 300, height: 200);
      img.fill(im, color: img.ColorRgb8(200, 50, 50));
      im.exif.imageIfd['Make'] = 'GizliMarka';
      im.exif.gpsIfd.gpsLatitude = 38.35;
      final withExif = Uint8List.fromList(img.encodeJpg(im));
      expect(img.decodeJpg(withExif)!.exif.isEmpty, isFalse);
      final out = shrinkPhoto(withExif)!;
      expect(out[0], 0xFF);
      expect(out[1], 0xD8);
      final dec = img.decodeJpg(out)!;
      expect(dec.exif.gpsIfd.hasGPSLatitude, isFalse);
      expect(dec.exif.imageIfd.hasMake, isFalse);
    });

    test('PH-5 kayıt planı: yalnız değişen yuvalar yazılır, fazlalar silinir', () {
      // değişmeden
      void check(List<int?> o, int prev, List<int> w, List<int> d) {
        final p = planPhotoWrites(o, prev);
        expect(p.writes, w);
        expect(p.deletes, d);
      }

      check([0, 1], 2, [], []);
      // yeni eklendi
      check([0, 1, null], 2, [2], []);
      // ortadan silindi: 2. yuva 1'e kayar, eski 2 silinir
      check([0, 2], 3, [1], [2]);
      // hepsi silindi
      check([], 3, [], [0, 1, 2]);
      // ilk kayıt
      check([null, null], 0, [0, 1], []);
    });
  });

  group('ItemPhoto modeli', () {
    test('PM-1 gidiş-dönüş ve bozuk kayıt null', () {
      final bytes = Uint8List.fromList([1, 2, 3, 250]);
      final p = ItemPhoto.fromMap('i1_0', {
        'itemId': 'i1',
        'order': 0,
        'inlineData': base64Encode(bytes),
        'createdBy': 'u1',
      })!;
      expect(p.bytes, bytes);
      expect(p.order, 0);
      expect(encodePhoto(bytes), base64Encode(bytes));
      expect(ItemPhoto.fromMap('x', {'inlineData': '###', 'order': 0}), isNull);
      expect(ItemPhoto.fromMap('x', {'inlineData': '', 'order': 0}), isNull);
      expect(ItemPhoto.fromMap('x', {'inlineData': 'AAAA', 'order': '0'}), isNull);
      expect(ItemPhoto.fromMap('x', {}), isNull);
    });
  });

  group('PhotoDraft ve PhotoProvider', () {
    test('PD-1 en çok 3, kaldırma, changed', () {
      final d = PhotoDraft([testPhoto(0), testPhoto(1)]);
      expect(d.changed, isFalse);
      expect(d.previousCount, 2);
      expect(d.add(tinyPng), isTrue);
      expect(d.canAdd, isFalse);
      expect(d.add(tinyPng), isFalse);
      expect(d.items.length, 3);
      expect(d.changed, isTrue);
      d.removeAt(2);
      expect(d.changed, isFalse);
      d.removeAt(0); // [1] → yuva 0'a kayar
      expect(d.changed, isTrue);
    });

    test('PP-1 seçim: taslağa eklenir; iptal sessiz; hata mesajları', () async {
      final picker = FakePhotoPicker();
      final p = PhotoProvider(FakePhotoRepository(), picker);
      final d = PhotoDraft();
      expect(await p.pickInto(d, PhotoSource.camera), isTrue);
      expect(picker.picked, [PhotoSource.camera]);
      expect(d.items.length, 1);

      const msgs = {
        PhotoFailure.denied: 'Kamera/galeri izni verilmedi.',
        PhotoFailure.deniedForever: 'İzin kapalı. Ayarlardan izin verin.',
        PhotoFailure.invalid: 'Bu dosya bir fotoğraf değil.',
        PhotoFailure.tooLarge: 'Fotoğraf çok büyük; farklı bir fotoğraf deneyin.',
        PhotoFailure.unknown: 'Fotoğraf alınamadı.',
      };
      for (final e in msgs.entries) {
        picker.failure = e.key;
        expect(await p.pickInto(d, PhotoSource.gallery), isFalse);
        expect(p.error, e.value);
      }
      picker.failure = PhotoFailure.cancelled;
      expect(await p.pickInto(d, PhotoSource.gallery), isFalse);
      expect(p.error, isNull);
      expect(d.items.length, 1);
    });

    test('PP-2 dolu taslakta seçici hiç açılmaz', () async {
      final picker = FakePhotoPicker();
      final p = PhotoProvider(FakePhotoRepository(), picker);
      final d = PhotoDraft([testPhoto(0), testPhoto(1), testPhoto(2)]);
      expect(await p.pickInto(d, PhotoSource.camera), isFalse);
      expect(picker.picked, isEmpty);
    });

    test('PP-3 kaydet: parametreler doğru; hata iletilir; count 0 okuma yapmaz', () async {
      final repo = FakePhotoRepository();
      final p = PhotoProvider(repo, FakePhotoPicker());
      final d = PhotoDraft([testPhoto(0)])..add(tinyPng);
      expect(await p.save('i1', 'u1', d), isTrue);
      final s = repo.saves.single;
      expect((s.itemId, s.uid, s.photos.length, s.previous), ('i1', 'u1', 2, 1));
      repo.writeError = Exception('izin yok');
      expect(await p.save('i1', 'u1', d), isFalse);
      expect(p.error, isNotNull);
      expect(await p.load('i1', 0), isEmpty);
      expect(repo.loads, isEmpty);
    });
  });
}

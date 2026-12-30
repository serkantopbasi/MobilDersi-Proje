import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

/// Firestore çevrimdışıyken yazmayı hata vermeden sıraya alır. Bu yüzden her
/// kullanıcı yazmasından önce sunucuya ulaşılabildiği yoklanır (docs/02 §6).
const probeTimeout = Duration(seconds: 8);

/// [probe] sunucudan yanıt alamazsa `unavailable` hatası fırlatır. Yetki reddi
/// gibi diğer hatalar da yanıttır; yazmaya izin verilir, asıl karar kurallarda.
Future<void> checkOnline(
  Future<void> Function() probe, {
  Duration timeout = probeTimeout,
}) async {
  try {
    await probe().timeout(timeout);
  } on TimeoutException {
    throw _offline();
  } on FirebaseException catch (e) {
    if (e.code == 'unavailable') throw _offline();
  }
}

FirebaseException _offline() =>
    FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');

/// Bağlantı varsa [write] çalışır; yoksa hiçbir şey sıraya girmez.
Future<T> whenOnline<T>(
  FirebaseFirestore db,
  Future<T> Function() write,
) async {
  await checkOnline(
    () => db
        .collection('app_settings')
        .doc('global')
        .get(const GetOptions(source: Source.server)),
  );
  return write();
}

import 'package:cloud_firestore/cloud_firestore.dart';

const offlineText = 'İnternet bağlantısı yok. Bağlantınızı kontrol edin.';

/// Hata bağlantı yokluğundan mı?
bool isOffline(Object error) =>
    error is FirebaseException &&
    (error.code == 'unavailable' || error.code == 'network-request-failed');

/// Veri hatalarını kullanıcıya gösterilecek Türkçe mesaja çevirir.
/// Ayrıntı sızdırılmaz.
String dataErrorMessage(Object error) {
  if (isOffline(error)) return offlineText;
  if (error is FirebaseException) {
    switch (error.code) {
      case 'permission-denied':
        return 'Bu işlem için yetkiniz yok.';
      case 'failed-precondition':
        return 'Veri sorgusu henüz hazır değil. Lütfen biraz sonra tekrar deneyin.';
    }
  }
  return 'Beklenmeyen bir hata oluştu. Lütfen tekrar deneyin.';
}

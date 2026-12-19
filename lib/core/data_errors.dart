import 'package:cloud_firestore/cloud_firestore.dart';

/// Veri hatalarını kullanıcıya gösterilecek Türkçe mesaja çevirir.
/// Ayrıntı sızdırılmaz.
String dataErrorMessage(Object error) {
  if (error is FirebaseException) {
    switch (error.code) {
      case 'permission-denied':
        return 'Bu işlem için yetkiniz yok.';
      case 'failed-precondition':
        return 'Veri sorgusu henüz hazır değil. Lütfen biraz sonra tekrar deneyin.';
      case 'unavailable':
      case 'network-request-failed':
        return 'İnternet bağlantısı yok. Bağlantınızı kontrol edin.';
    }
  }
  return 'Beklenmeyen bir hata oluştu. Lütfen tekrar deneyin.';
}

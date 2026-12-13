import 'package:firebase_auth/firebase_auth.dart';

/// Firebase hatalarını kullanıcıya gösterilecek Türkçe mesaja çevirir.
String authErrorMessage(Object error) {
  if (error is FirebaseAuthException) {
    switch (error.code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'E-posta veya şifre hatalı.';
      case 'invalid-email':
        return 'Geçerli bir e-posta adresi girin.';
      case 'email-already-in-use':
        return 'Bu e-posta ile zaten bir hesap var.';
      case 'weak-password':
        return 'Şifre en az 6 karakter olmalı.';
      case 'user-disabled':
        return 'Bu hesap devre dışı bırakılmış.';
      case 'too-many-requests':
        return 'Çok fazla deneme yapıldı. Lütfen biraz sonra tekrar deneyin.';
      case 'network-request-failed':
        return 'İnternet bağlantısı yok. Bağlantınızı kontrol edin.';
      case 'operation-not-allowed':
        return 'E-posta/şifre girişi Firebase\'de etkin değil.';
    }
  }
  if (error is FirebaseException && error.code == 'permission-denied') {
    return 'Hesap oluşturulamadı. Lütfen tekrar deneyin.';
  }
  return 'Beklenmeyen bir hata oluştu. Lütfen tekrar deneyin.';
}

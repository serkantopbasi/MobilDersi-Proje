final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

String? validateName(String? v) =>
    (v == null || v.trim().isEmpty) ? 'Ad soyad gerekli.' : null;

String? validateEmail(String? v) {
  if (v == null || v.trim().isEmpty) return 'E-posta gerekli.';
  return _emailRe.hasMatch(v.trim()) ? null : 'Geçerli bir e-posta girin.';
}

String? validatePassword(String? v) {
  if (v == null || v.isEmpty) return 'Şifre gerekli.';
  return v.length < 6 ? 'Şifre en az 6 karakter olmalı.' : null;
}

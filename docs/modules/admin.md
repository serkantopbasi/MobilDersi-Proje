# Modül: admin

> Durum (2026-12-24): **A-1 (kullanıcı yönetimi) kodlandı; kural yayında, cihazda denenmedi.** Gereksinim: US-50…55. Veri: `04` §3.1, §3.17.

## 1. Aşamalar
| Adım | İçerik | Durum |
|---|---|---|
| A-1 | Kullanıcılar: liste, arama, rol atama, engelle/aç (US-50) | ✔ kod + test |
| A-2 | İşlem günlüğü ekranı ve filtre (US-54) | bekliyor |
| A-3 | Uygulama ayarları (US-55) | bekliyor |
| A-4 | Rol-yetki tablosu (US-52) | bekliyor |

US-51 (tanımlar) `reference-data` modülünde tamamlandı; US-53 (istatistik) `reports-statistics` modülündedir.

## 2. A-1
- **Kim:** yalnız `admin` (engelsiz).
- **Liste:** ada göre sıralı; ad veya e-posta ile arama; "Tümü / rol / Engelli" süzgeci.
- **Rol atama:** dört rolden biri, onaylı. **Engelle / engeli kaldır:** onaylı.
- **Koruma:** yönetici kendi rolünü ve engelini değiştiremez (kendini kilitlemesin).
- **Etki:** engellenen kullanıcı "engellendi" ekranını görür ve hiçbir yazma yapamaz; rol değişikliği anında yansır.
- **Günlük:** her değişiklik aynı toplu işlemde `audit_logs` kaydı yazar (`user.role_change`, `user.block`, `user.unblock`); kayıt değiştirilemez ve silinemez.
- **Kurallar:** yönetici başkasının yalnız `role`, `isBlocked`, `updatedAt` alanlarını değiştirir; `audit_logs` yalnız yönetici oluşturur/okur.
- **Sınır:** günlük kaydının yazılmasını uygulama sağlar; kurallar rol değişikliğinde kaydı zorunlu kılamaz. Kullanıcı hesabı silme yoktur (Cloud Functions yok).

## 3. Test
A-T1 sağlayıcı arama/süzgeç · A-T2 rol değiştirme ve onay · A-T3 engelle/aç · A-T4 kendi kartında eylem yok · A-T5 yetkisiz rol göremez · A-T6 hata iletisi · A-T7 küçük ekran ×2 taşma yok.

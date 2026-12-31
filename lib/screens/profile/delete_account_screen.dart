import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuthException;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/data_errors.dart';
import '../../repositories/account_repository.dart';
import '../../widgets/claim_widgets.dart';
import '../../widgets/error_banner.dart';

/// Hesap silme (docs/modules/account.md): şifre + onay.
class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({super.key, required this.uid});

  final String uid;

  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (_busy) return;
    if (_password.text.isEmpty) {
      setState(() => _error = 'Şifrenizi girin.');
      return;
    }
    final repo = context.read<AccountRepository>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await repo.reauthenticate(_password.text);
      final blocker = await repo.blocker(widget.uid);
      if (blocker != null) {
        _show(blocker);
        return;
      }
      if (!mounted) return;
      final ok = await confirmDialog(
        context,
        title: 'Hesap silinsin mi?',
        message: 'Bu işlem geri alınamaz.',
        action: 'Sil',
      );
      if (!ok) {
        _show(null);
        return;
      }
      await repo.deleteAccount(widget.uid);
      navigator.popUntil((r) => r.isFirst);
      messenger.showSnackBar(const SnackBar(content: Text('Hesabınız silindi.')));
    } on FirebaseAuthException catch (e) {
      _show(
        const ['wrong-password', 'invalid-credential'].contains(e.code)
            ? 'Şifre hatalı.'
            : 'Hesap silinemedi. Lütfen tekrar deneyin.',
      );
    } catch (e) {
      _show(dataErrorMessage(e));
    }
  }

  void _show(String? error) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Hesabımı sil')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.contentMaxWidth,
          ),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              const Text(
                'Profiliniz, giriş bilginiz, favorileriniz ve fotoğraflarınız '
                'silinir. Yayındaki ilanlarınız kapatılır, onay bekleyenler '
                'silinir.\n\nGeçmiş talep, teslim ve mesaj kayıtları karşı '
                'tarafta kalır; adınız bu kayıtlarda görünebilir.',
              ),
              const SizedBox(height: AppSpacing.sectionGap),
              TextField(
                controller: _password,
                obscureText: true,
                enabled: !_busy,
                decoration: const InputDecoration(labelText: 'Şifreniz'),
              ),
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.toBanner),
                ErrorBanner(message: _error!),
              ],
              const SizedBox(height: AppSpacing.toButton),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: theme.colorScheme.error,
                  foregroundColor: theme.colorScheme.onError,
                ),
                onPressed: _busy ? null : _delete,
                child: _busy
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Hesabımı kalıcı olarak sil'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

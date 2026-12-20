import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/validators.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/password_strength_meter.dart';

/// Kayıt ekranı. Şartname: `docs/prompts/register-screen.md`.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _confirmKey = GlobalKey<FormFieldState<String>>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmFocus = FocusNode();

  bool _obscure = true; // iki şifre alanı için ortak
  bool _submitted = false; // ilk gönderimden sonra anlık doğrulama açılır

  /// Anlık doğrulama alan bazında verilir (bkz. giriş şartnamesi §6).
  AutovalidateMode get _autovalidate => _submitted
      ? AutovalidateMode.onUserInteraction
      : AutovalidateMode.disabled;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    _nameFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = context.read<AuthProvider>();
    if (auth.busy) return; // çift dokunma koruması
    FocusScope.of(context).unfocus();
    setState(() => _submitted = true);

    if (!_formKey.currentState!.validate()) {
      // İlk hatalı alana odaklan (sıra: ad, e-posta, şifre, tekrar).
      final target = validateName(_name.text) != null
          ? _nameFocus
          : validateEmail(_email.text) != null
          ? _emailFocus
          : validateNewPassword(_password.text) != null
          ? _passwordFocus
          : _confirmFocus;
      target.requestFocus();
      return;
    }

    final ok = await auth.register(
      normalizeName(_name.text),
      normalizeEmail(_email.text),
      _password.text, // şifre değiştirilmez
    );
    if (!mounted) return;
    if (ok) {
      TextInput.finishAutofillContext();
      // AuthGate ana sayfayı gösterir; bu ekranı kapat.
      Navigator.of(context).popUntil((r) => r.isFirst);
    } else if (auth.errorCode == 'email-already-in-use') {
      _emailFocus.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final theme = Theme.of(context);

    return PopScope(
      canPop: !auth.busy, // kayıt sürerken geri tuşu engellenir
      child: Scaffold(
        appBar: AppBar(title: const Text('Kayıt ol')),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppSpacing.contentMaxWidth,
                ),
                child: AutofillGroup(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Hesap oluştur',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Bilgilerini gir',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.titleToForm),
                        TextFormField(
                          controller: _name,
                          focusNode: _nameFocus,
                          autovalidateMode: _autovalidate,
                          enabled: !auth.busy,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          autocorrect: false,
                          enableSuggestions: false,
                          autofillHints: const [AutofillHints.name],
                          decoration: const InputDecoration(
                            labelText: 'Ad soyad',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          validator: validateName,
                          onChanged: (_) => auth.clearError(),
                          onFieldSubmitted: (_) => _emailFocus.requestFocus(),
                        ),
                        const SizedBox(height: AppSpacing.fieldGap),
                        TextFormField(
                          controller: _email,
                          focusNode: _emailFocus,
                          autovalidateMode: _autovalidate,
                          enabled: !auth.busy,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autocorrect: false,
                          enableSuggestions: false,
                          autofillHints: const [AutofillHints.email],
                          decoration: const InputDecoration(
                            labelText: 'E-posta',
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                          validator: validateEmail,
                          onChanged: (_) => auth.clearError(),
                          onFieldSubmitted: (_) =>
                              _passwordFocus.requestFocus(),
                        ),
                        const SizedBox(height: AppSpacing.fieldGap),
                        TextFormField(
                          controller: _password,
                          focusNode: _passwordFocus,
                          autovalidateMode: _autovalidate,
                          enabled: !auth.busy,
                          obscureText: _obscure,
                          textInputAction: TextInputAction.next,
                          autocorrect: false,
                          enableSuggestions: false,
                          autofillHints: const [AutofillHints.newPassword],
                          decoration: InputDecoration(
                            labelText: 'Şifre',
                            helperText:
                                'En az 8 karakter, en az bir harf ve bir rakam.',
                            helperMaxLines: 2,
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              tooltip: _obscure
                                  ? 'Şifreyi göster'
                                  : 'Şifreyi gizle',
                              icon: Icon(
                                _obscure
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () =>
                                  setState(() => _obscure = !_obscure),
                            ),
                          ),
                          validator: validateNewPassword,
                          onChanged: (_) {
                            auth.clearError();
                            setState(() {}); // şifre gücü göstergesi
                            // Çapraz doğrulama: dolu tekrar alanı yeniden doğrulanır.
                            if (_confirm.text.isNotEmpty) {
                              _confirmKey.currentState?.validate();
                            }
                          },
                          onFieldSubmitted: (_) => _confirmFocus.requestFocus(),
                        ),
                        PasswordStrengthMeter(password: _password.text),
                        const SizedBox(height: AppSpacing.fieldGap),
                        TextFormField(
                          key: _confirmKey,
                          controller: _confirm,
                          focusNode: _confirmFocus,
                          autovalidateMode: _autovalidate,
                          enabled: !auth.busy,
                          obscureText: _obscure,
                          textInputAction: TextInputAction.done,
                          autocorrect: false,
                          enableSuggestions: false,
                          autofillHints: const [AutofillHints.newPassword],
                          decoration: const InputDecoration(
                            labelText: 'Şifre tekrar',
                            prefixIcon: Icon(Icons.lock_outline),
                          ),
                          validator: (v) => v != _password.text
                              ? 'Şifreler eşleşmiyor.'
                              : null,
                          onChanged: (_) => auth.clearError(),
                          onFieldSubmitted: (_) => _submit(),
                        ),
                        if (auth.error != null) ...[
                          const SizedBox(height: AppSpacing.toBanner),
                          ErrorBanner(message: auth.error!),
                        ],
                        const SizedBox(height: AppSpacing.toButton),
                        FilledButton(
                          onPressed: auth.busy ? null : _submit,
                          child: auth.busy
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Kayıt ol'),
                        ),
                        const SizedBox(height: AppSpacing.buttonGap),
                        TextButton(
                          onPressed: auth.busy
                              ? null
                              : () => Navigator.of(context).maybePop(),
                          child: const Text('Zaten hesabın var mı? Giriş yap'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

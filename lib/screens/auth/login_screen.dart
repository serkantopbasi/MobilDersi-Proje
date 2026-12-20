import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/validators.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/brand_scaffold.dart';
import '../../widgets/error_banner.dart';
import 'register_screen.dart';

/// Giriş ekranı. Şartname: `docs/prompts/login-screen.md`.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailKey = GlobalKey<FormFieldState<String>>();
  final _passwordKey = GlobalKey<FormFieldState<String>>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  bool _obscure = true;
  bool _submitted = false; // ilk gönderimden sonra anlık doğrulama açılır
  Timer? _ticker;

  /// Anlık doğrulama alan bazında verilir: `Form` düzeyinde verilirse bir alan
  /// etkileşim görünce tüm alanlar doğrulanır ve temizlenen şifre alanı hata gösterir.
  AutovalidateMode get _autovalidate => _submitted
      ? AutovalidateMode.onUserInteraction
      : AutovalidateMode.disabled;

  @override
  void initState() {
    super.initState();
    // Kilit uygulama boyunca yaşar; ekrana dönüldüğünde geri sayım sürmeli.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _startTickerIfLocked();
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _email.dispose();
    _password.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _startTickerIfLocked() {
    _ticker?.cancel();
    if (!context.read<AuthProvider>().isLocked) return;
    _ticker = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (!context.read<AuthProvider>().isLocked) t.cancel();
      setState(() {}); // geri sayımı yenile
    });
  }

  Future<void> _submit() async {
    final auth = context.read<AuthProvider>();
    if (auth.busy || auth.isLocked) return; // çift dokunma koruması
    FocusScope.of(context).unfocus();
    setState(() => _submitted = true);

    if (!_formKey.currentState!.validate()) {
      // İlk hatalı alana odaklan.
      (validateEmail(_email.text) != null ? _emailFocus : _passwordFocus)
          .requestFocus();
      return;
    }

    final ok = await auth.signIn(_email.text.trim(), _password.text);
    if (!mounted) return;
    if (ok) {
      TextInput.finishAutofillContext();
      return; // AuthGate ana sayfayı açar
    }
    _startTickerIfLocked();
    if (auth.credentialError) {
      // Kimlik hatası: şifreyi temizle, e-postayı koru.
      _passwordKey.currentState?.reset();
      if (!auth.isLocked) _passwordFocus.requestFocus();
    }
  }

  Future<void> _forgotPassword() async {
    final auth = context.read<AuthProvider>();
    final messenger = ScaffoldMessenger.of(context);
    if (_email.text.trim().isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Önce e-posta adresini yaz.')),
      );
      return;
    }
    // Yalnızca e-posta alanı doğrulanır; şifre alanına bakılmaz.
    if (!(_emailKey.currentState?.validate() ?? false)) return;
    final ok = await auth.sendPasswordReset(_email.text.trim());
    if (ok && mounted) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Şifre sıfırlama bağlantısı e-postana gönderildi.'),
        ),
      );
    }
  }

  void _openRegister() {
    context.read<AuthProvider>().clearError();
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const RegisterScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final theme = Theme.of(context);
    final locked = auth.isLocked;
    final seconds = (auth.lockRemaining.inMilliseconds / 1000).ceil();

    final Widget buttonChild;
    if (auth.busy) {
      buttonChild = const SizedBox(
        height: 20,
        width: 20,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    } else if (locked) {
      buttonChild = Text('Tekrar dene ($seconds)');
    } else {
      buttonChild = const Text('Giriş yap');
    }

    final content = SafeArea(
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
                      Semantics(
                        label: 'Kayıp Eşya Takip logosu',
                        child: Image.asset(
                          'assets/logo/logo.png',
                          height: AppSpacing.logoHeight,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.logoToTitle),
                      Text(
                        'Kayıp Eşya Takip',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Hesabına giriş yap',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.titleToForm),
                      TextFormField(
                        key: _emailKey,
                        autovalidateMode: _autovalidate,
                        controller: _email,
                        focusNode: _emailFocus,
                        enabled: !auth.busy,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autocorrect: false,
                        enableSuggestions: false,
                        autofillHints: const [
                          AutofillHints.email,
                          AutofillHints.username,
                        ],
                        decoration: const InputDecoration(
                          labelText: 'E-posta',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        validator: validateEmail,
                        onChanged: (_) => auth.clearError(),
                        onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
                      ),
                      const SizedBox(height: AppSpacing.fieldGap),
                      TextFormField(
                        key: _passwordKey,
                        autovalidateMode: _autovalidate,
                        controller: _password,
                        focusNode: _passwordFocus,
                        enabled: !auth.busy,
                        obscureText: _obscure,
                        textInputAction: TextInputAction.done,
                        autocorrect: false,
                        enableSuggestions: false,
                        autofillHints: const [AutofillHints.password],
                        decoration: InputDecoration(
                          labelText: 'Şifre',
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
                        validator: validatePassword,
                        onChanged: (_) => auth.clearError(),
                        onFieldSubmitted: (_) => _submit(),
                      ),
                      if (auth.error != null) ...[
                        const SizedBox(height: AppSpacing.toBanner),
                        ErrorBanner(message: auth.error!),
                      ],
                      const SizedBox(height: AppSpacing.toButton),
                      FilledButton(
                        onPressed: (auth.busy || locked) ? null : _submit,
                        child: buttonChild,
                      ),
                      const SizedBox(height: AppSpacing.buttonGap),
                      TextButton(
                        onPressed: auth.busy ? null : _forgotPassword,
                        child: const Text('Şifremi unuttum'),
                      ),
                      TextButton(
                        onPressed: auth.busy ? null : _openRegister,
                        child: const Text('Hesabın yok mu? Kayıt ol'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
    );
    // Misafir kabuğundan açıldıysa geri dönüş düğmesi (docs/prompts/guest-access.md §4.4).
    return BrandScaffold(
      body: Stack(
        children: [
          content,
          if (Navigator.of(context).canPop())
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: IconButton(
                  tooltip: 'Geri',
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

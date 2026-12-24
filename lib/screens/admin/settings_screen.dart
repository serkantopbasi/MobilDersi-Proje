import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../models/app_settings.dart';
import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/claim_widgets.dart';
import '../../widgets/role_guard.dart';

/// Uygulama ayarları (yalnız admin) — docs/modules/admin.md §5.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ayarlar')),
    body: const RoleGuard(allowed: {UserRole.admin}, child: _Body()),
  );
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    if (!settings.loaded) {
      return StateListBody(
        loading: settings.error == null,
        error: settings.error,
        onRetry: settings.retry,
        isEmpty: true,
        emptyIcon: Icons.settings_outlined,
        emptyTitle: '',
        children: const [],
      );
    }
    return _Form(initial: settings.value);
  }
}

class _Form extends StatefulWidget {
  const _Form({required this.initial});

  final AppSettings initial;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  final _key = GlobalKey<FormState>();
  late final _fields = {
    for (final k in SettingKey.values)
      k: TextEditingController(text: '${widget.initial[k]}'),
  };

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final error = await context.read<SettingsProvider>().save(
      context.read<AuthProvider>().profile,
      AppSettings({
        for (final e in _fields.entries) e.key: int.parse(e.value.text),
      }),
    );
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error ?? 'Ayarlar kaydedildi.')));
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<SettingsProvider>().busy;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSpacing.contentMaxWidth),
        child: Form(
          key: _key,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final k in SettingKey.values) ...[
                  Text(k.label, style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 6),
                  TextFormField(
                    key: ValueKey(k.name),
                    controller: _fields[k],
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      helperText: '${k.min}–${k.max}, varsayılan ${k.fallback}',
                      helperMaxLines: 2,
                    ),
                    validator: (v) {
                      final n = int.tryParse(v ?? '');
                      return n == null || n < k.min || n > k.max
                          ? '${k.min} ile ${k.max} arasında olmalı.'
                          : null;
                    },
                  ),
                  const SizedBox(height: 16),
                ],
                const Text(
                  'Yeni değerler bundan sonraki işlemlerde geçerlidir; '
                  'eski ilanların süresi değişmez.',
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: busy ? null : _save,
                  child: const Text('Kaydet'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

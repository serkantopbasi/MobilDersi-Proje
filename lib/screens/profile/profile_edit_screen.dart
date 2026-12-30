import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/data_errors.dart';
import '../../core/app_theme.dart';
import '../../core/validators.dart';
import '../../models/app_user.dart';
import '../../providers/reference_provider.dart';
import '../../repositories/profile_repository.dart';
import '../../widgets/error_banner.dart';

/// Profili düzenle — docs/modules/profile-settings.md §2.
class ProfileEditScreen extends StatefulWidget {
  const ProfileEditScreen({super.key, required this.profile});

  final AppUser profile;

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  final _key = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.profile.displayName);
  late final _phone = TextEditingController(text: widget.profile.phone);
  late String? _districtId = widget.profile.districtId;
  late bool _visible = widget.profile.phoneVisible;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save(String? districtId) async {
    if (!_key.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<ProfileRepository>().update(
        widget.profile.uid,
        displayName: normalizeName(_name.text),
        phone: normalizeMobile(_phone.text),
        phoneVisible: _visible,
        districtId: districtId,
      );
      messenger.showSnackBar(
        const SnackBar(content: Text('Profil güncellendi.')),
      );
      navigator.pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = isOffline(e)
              ? offlineText
              : 'Profil kaydedilemedi. Tekrar deneyin.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final districts = context.watch<ReferenceProvider>().activeDistricts;
    // Kayıtlı ilçe listede yoksa (pasif ya da henüz yüklenmedi) seçili gösterilmez,
    // ama kayıtta korunur.
    final shown = districts.any((d) => d.id == _districtId)
        ? _districtId
        : null;
    const gap = SizedBox(height: AppSpacing.fieldGap);
    return Scaffold(
      appBar: AppBar(title: const Text('Profili düzenle')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.contentMaxWidth,
          ),
          child: Form(
            key: _key,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_error != null) ...[ErrorBanner(message: _error!), gap],
                  TextFormField(
                    key: const ValueKey('name'),
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Ad soyad'),
                    validator: validateName,
                  ),
                  gap,
                  DropdownButtonFormField<String?>(
                    key: ValueKey('district$shown'),
                    isExpanded: true,
                    initialValue: shown,
                    decoration: const InputDecoration(labelText: 'İlçe'),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('Seçilmedi'),
                      ),
                      for (final d in districts)
                        DropdownMenuItem(value: d.id, child: Text(d.name)),
                    ],
                    onChanged: (v) => setState(() => _districtId = v),
                  ),
                  gap,
                  TextFormField(
                    key: const ValueKey('phone'),
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Telefon (isteğe bağlı)',
                      hintText: '05XX XXX XX XX',
                    ),
                    validator: validateMobile,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Teslimde telefonumu paylaş'),
                    subtitle: const Text(
                      'Paylaşım henüz etkin değil; tercihin kaydedilir.',
                    ),
                    value: _visible,
                    onChanged: (v) => setState(() => _visible = v),
                  ),
                  gap,
                  FilledButton(
                    onPressed: _busy ? null : () => _save(_districtId),
                    child: const Text('Kaydet'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

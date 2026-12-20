import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_user.dart';
import '../providers/auth_provider.dart';
import '../providers/items_provider.dart';

/// Giriş yapmış kullanıcı için ilan akışlarını açar; kullanıcı/yetki değişirse
/// yeniden başlatır, ağaçtan kalkınca kapatır.
class ItemsScope extends StatefulWidget {
  const ItemsScope({super.key, required this.child});

  final Widget child;

  @override
  State<ItemsScope> createState() => _ItemsScopeState();
}

class _ItemsScopeState extends State<ItemsScope> {
  late final ItemsProvider _items;

  @override
  void initState() {
    super.initState();
    _items = context.read<ItemsProvider>();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.watch<AuthProvider>();
    final profile = auth.profile;
    if (profile == null) {
      // Misafir: yalnız yayındaki ilanlar. Giriş yapılıyorsa profil gelene dek bekle.
      if (auth.isGuest) _items.startGuest();
      return;
    }
    final staff =
        profile.role == UserRole.moderator || profile.role == UserRole.admin;
    // Build sırasında bildirim göndermemek için start içinde notify yok; akışlar
    // ilk veriyi geldiğinde bildirir.
    _items.start(profile.uid, isStaff: staff);
  }

  @override
  void dispose() {
    _items.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

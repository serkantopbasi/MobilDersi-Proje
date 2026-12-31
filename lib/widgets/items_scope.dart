import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_user.dart';
import '../providers/chat_reports_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/favorites_provider.dart';
import '../providers/items_provider.dart';
import '../providers/reports_provider.dart';
import '../providers/role_permissions_provider.dart';
import '../providers/saved_search_provider.dart';
import '../providers/settings_provider.dart';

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
  ReportsProvider? _reports;
  ChatReportsProvider? _chatReports;
  FavoritesProvider? _favorites;
  SettingsProvider? _settings;
  RolePermissionsProvider? _roles;
  SavedSearchProvider? _searches;

  @override
  void initState() {
    super.initState();
    _items = context.read<ItemsProvider>();
    _reports = context.read<ReportsProvider?>();
    _chatReports = context.read<ChatReportsProvider?>();
    _favorites = context.read<FavoritesProvider?>();
    _settings = context.read<SettingsProvider?>();
    _roles = context.read<RolePermissionsProvider?>();
    _searches = context.read<SavedSearchProvider?>();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.watch<AuthProvider>();
    final profile = auth.profile;
    if (profile == null) {
      _reports?.stop();
      _chatReports?.stop();
      _favorites?.stop();
      _settings?.stop();
      _roles?.stop();
      _searches?.stop();
      // Misafir: yalnız yayındaki ilanlar. Giriş yapılıyorsa profil gelene dek bekle.
      if (auth.isGuest) _items.startGuest();
      return;
    }
    final staff =
        profile.role == UserRole.moderator || profile.role == UserRole.admin;
    // Build sırasında bildirim göndermemek için start içinde notify yok; akışlar
    // ilk veriyi geldiğinde bildirir.
    _items.start(profile.uid, isStaff: staff);
    _reports?.start(profile.uid, isStaff: staff);
    _chatReports?.start(profile.uid, isStaff: staff);
    profile.role == UserRole.viewer
        ? _favorites?.stop()
        : _favorites?.start(profile.uid);
    _settings?.start();
    _roles?.start();
    profile.role == UserRole.viewer
        ? _searches?.stop()
        : _searches?.start(profile.uid);
  }

  @override
  void dispose() {
    _items.stop();
    _reports?.stop();
    _chatReports?.stop();
    _favorites?.stop();
    _settings?.stop();
    _roles?.stop();
    _searches?.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

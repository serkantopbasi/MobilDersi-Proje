import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_user.dart';
import '../providers/auth_provider.dart';
import '../providers/messages_provider.dart';
import '../providers/notifications_provider.dart';

/// Konuşma ve bildirim okundu akışlarını oturuma göre açar/kapatır. Sağlayıcı yoksa (testler) bir şey yapmaz.
class MessagesScope extends StatefulWidget {
  const MessagesScope({super.key, required this.child});

  final Widget child;

  @override
  State<MessagesScope> createState() => _MessagesScopeState();
}

class _MessagesScopeState extends State<MessagesScope> {
  MessagesProvider? _messages;
  NotificationsProvider? _notifications;

  @override
  void initState() {
    super.initState();
    _messages = context.read<MessagesProvider?>();
    _notifications = context.read<NotificationsProvider?>();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final profile = context.watch<AuthProvider>().profile;
    if (profile == null || profile.role == UserRole.viewer) {
      _messages?.stop();
      _notifications?.stop();
    } else {
      _messages?.start(profile.uid);
      _notifications?.start(profile.uid);
    }
  }

  @override
  void dispose() {
    _messages?.stop();
    _notifications?.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

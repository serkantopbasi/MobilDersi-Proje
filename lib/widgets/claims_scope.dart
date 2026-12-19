import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_user.dart';
import '../providers/auth_provider.dart';
import '../providers/claims_provider.dart';

/// Talep/eşleşme/teslim akışlarını açar. `viewer` bu verilere erişemez; akış açılmaz.
class ClaimsScope extends StatefulWidget {
  const ClaimsScope({super.key, required this.child});

  final Widget child;

  @override
  State<ClaimsScope> createState() => _ClaimsScopeState();
}

class _ClaimsScopeState extends State<ClaimsScope> {
  late final ClaimsProvider _claims;

  @override
  void initState() {
    super.initState();
    _claims = context.read<ClaimsProvider>();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final profile = context.watch<AuthProvider>().profile;
    if (profile == null || profile.role == UserRole.viewer) {
      _claims.stop();
      return;
    }
    final staff =
        profile.role == UserRole.moderator || profile.role == UserRole.admin;
    _claims.start(profile.uid, isStaff: staff);
  }

  @override
  void dispose() {
    _claims.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

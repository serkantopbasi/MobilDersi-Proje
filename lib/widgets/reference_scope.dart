import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/reference_provider.dart';

/// Giriş yapmış kullanıcı için referans veri akışlarını açar, ağaçtan kalkınca kapatır
/// (kurallar girişsiz okumayı reddettiği için akışlar yalnızca bu kapsamda çalışır).
class ReferenceScope extends StatefulWidget {
  const ReferenceScope({super.key, required this.child});

  final Widget child;

  @override
  State<ReferenceScope> createState() => _ReferenceScopeState();
}

class _ReferenceScopeState extends State<ReferenceScope> {
  late final ReferenceProvider _provider;

  @override
  void initState() {
    super.initState();
    _provider = context.read<ReferenceProvider>()..start();
  }

  @override
  void dispose() {
    _provider.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

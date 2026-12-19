import 'package:flutter/material.dart';

/// Kategori ikon anahtarı → Material ikonu (docs/prompts/reference-data.md §4.4).
const categoryIconKeys = [
  'wallet',
  'phone',
  'key',
  'bag',
  'document',
  'devices',
  'clothes',
  'pets',
  'other',
];

IconData categoryIcon(String key) => switch (key) {
      'wallet' => Icons.account_balance_wallet_outlined,
      'phone' => Icons.smartphone,
      'key' => Icons.vpn_key_outlined,
      'bag' => Icons.work_outline,
      'document' => Icons.description_outlined,
      'devices' => Icons.devices_other,
      'clothes' => Icons.checkroom,
      'pets' => Icons.pets,
      _ => Icons.category_outlined,
    };

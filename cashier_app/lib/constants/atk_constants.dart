import 'package:flutter/material.dart';

/// Konstanta resmi domain usaha ATK sesuai kontrak di AGENT.md.
abstract final class AtkConstants {
  static const String allCategory = 'Semua';

  static const List<String> categories = [
    'Alat Tulis',
    'Kertas & Buku',
    'Perlengkapan Kantor',
    'Map & Arsip',
    'Perekat & Gunting',
    'Lainnya',
  ];

  static const List<String> units = [
    'pcs',
    'pak',
    'lusin',
    'rim',
    'box',
    'buah',
    'set',
    'roll',
  ];

  static const List<String> paymentMethods = [
    'Tunai',
    'QRIS',
    'Transfer',
  ];

  static const List<int> quickCashNominals = [
    10000,
    20000,
    50000,
    100000,
  ];

  static IconData iconForCategory(String category) {
    return switch (category.toLowerCase()) {
      'alat tulis' => Icons.edit_outlined,
      'kertas & buku' => Icons.menu_book_outlined,
      'perlengkapan kantor' => Icons.business_center_outlined,
      'map & arsip' => Icons.folder_outlined,
      'perekat & gunting' => Icons.content_cut_outlined,
      _ => Icons.inventory_2_outlined,
    };
  }

  static Color colorForCategory(String category) {
    return switch (category.toLowerCase()) {
      'alat tulis' => const Color(0xFF1E4E68),
      'kertas & buku' => const Color(0xFF0F9D8A),
      'perlengkapan kantor' => const Color(0xFF4F46E5),
      'map & arsip' => const Color(0xFFD97706),
      'perekat & gunting' => const Color(0xFFDB2777),
      _ => const Color(0xFF475569),
    };
  }

  static IconData iconForPaymentMethod(String method) {
    return switch (method.toLowerCase()) {
      'tunai' || 'cash' => Icons.payments_outlined,
      'qris' => Icons.qr_code_2_rounded,
      'transfer' => Icons.account_balance_outlined,
      _ => Icons.receipt_long_outlined,
    };
  }
}

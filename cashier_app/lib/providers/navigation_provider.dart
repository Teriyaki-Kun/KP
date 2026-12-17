import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Indeks tab navigasi utama:
/// 0 = Beranda, 1 = Kasir, 2 = Produk, 3 = Riwayat
final navIndexProvider = StateProvider<int>((_) => 0);

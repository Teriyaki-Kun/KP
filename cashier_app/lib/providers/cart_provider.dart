import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/cart_item.dart';
import '../models/product.dart';

/// Hasil aksi penambahan/perubahan jumlah item di keranjang.
enum CartActionStatus {
  ok,
  outOfStock,
  maxStockReached,
}

/// Mengelola state keranjang belanja dengan validasi stok barang.
class CartNotifier extends StateNotifier<List<CartItem>> {
  CartNotifier() : super([]);

  /// Menambahkan 1 unit produk ke keranjang dengan pengecekan stok.
  CartActionStatus addProduct(Product product) {
    if (product.stock <= 0) {
      return CartActionStatus.outOfStock;
    }

    final index = state.indexWhere((ci) => ci.product.id == product.id);
    if (index >= 0) {
      final current = state[index];
      if (current.quantity >= product.stock) {
        return CartActionStatus.maxStockReached;
      }
      final updated = [...state];
      updated[index] = current.copyWith(
        product: product,
        quantity: current.quantity + 1,
      );
      state = updated;
      return CartActionStatus.ok;
    }

    state = [...state, CartItem(product: product, quantity: 1)];
    return CartActionStatus.ok;
  }

  /// Menghapus produk dari keranjang.
  void removeProduct(String productId) {
    state = state.where((ci) => ci.product.id != productId).toList();
  }

  /// Menambah jumlah item sebanyak 1 (tidak boleh melebihi stok).
  CartActionStatus incrementQuantity(String productId) {
    final index = state.indexWhere((ci) => ci.product.id == productId);
    if (index < 0) return CartActionStatus.ok;

    final item = state[index];
    if (item.product.stock <= 0) return CartActionStatus.outOfStock;
    if (item.quantity >= item.product.stock) {
      return CartActionStatus.maxStockReached;
    }

    final updated = [...state];
    updated[index] = item.copyWith(quantity: item.quantity + 1);
    state = updated;
    return CartActionStatus.ok;
  }

  /// Mengurangi jumlah item sebanyak 1; menghapus item bila mencapai 0.
  void decrementQuantity(String productId) {
    final next = <CartItem>[];
    for (final ci in state) {
      if (ci.product.id == productId) {
        if (ci.quantity > 1) {
          next.add(ci.copyWith(quantity: ci.quantity - 1));
        }
      } else {
        next.add(ci);
      }
    }
    state = next;
  }

  /// Mengatur jumlah item secara langsung (mis. dari input angka di keranjang).
  CartActionStatus setQuantity(String productId, int quantity) {
    final index = state.indexWhere((ci) => ci.product.id == productId);
    if (index < 0) return CartActionStatus.ok;

    if (quantity <= 0) {
      removeProduct(productId);
      return CartActionStatus.ok;
    }

    final item = state[index];
    if (item.product.stock <= 0) {
      removeProduct(productId);
      return CartActionStatus.outOfStock;
    }

    final clamped =
        quantity > item.product.stock ? item.product.stock : quantity;
    final updated = [...state];
    updated[index] = item.copyWith(quantity: clamped);
    state = updated;

    return quantity > item.product.stock
        ? CartActionStatus.maxStockReached
        : CartActionStatus.ok;
  }

  /// Jumlah produk tertentu yang saat ini berada di keranjang.
  int quantityOf(String productId) {
    for (final ci in state) {
      if (ci.product.id == productId) return ci.quantity;
    }
    return 0;
  }

  /// Kosongkan seluruh keranjang.
  void clear() => state = [];
}

final cartProvider = StateNotifierProvider<CartNotifier, List<CartItem>>(
  (_) => CartNotifier(),
);

/// Total harga semua item di keranjang.
final cartTotalProvider = Provider<double>((ref) {
  final items = ref.watch(cartProvider);
  return items.fold<double>(0, (sum, ci) => sum + ci.subtotal);
});

/// Total jumlah unit semua item di keranjang.
final cartItemCountProvider = Provider<int>((ref) {
  final items = ref.watch(cartProvider);
  return items.fold<int>(0, (sum, ci) => sum + ci.quantity);
});

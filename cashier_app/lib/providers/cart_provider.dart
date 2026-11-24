import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/cart_item.dart';
import '../models/product.dart';

/// Manages the shopping cart state.
class CartNotifier extends StateNotifier<List<CartItem>> {
  CartNotifier() : super([]);

  /// Add a product to the cart (or increment its quantity if already present).
  void addProduct(Product product) {
    final index = state.indexWhere((ci) => ci.product.id == product.id);
    if (index >= 0) {
      final updated = [...state];
      updated[index] =
          updated[index].copyWith(quantity: updated[index].quantity + 1);
      state = updated;
    } else {
      state = [...state, CartItem(product: product)];
    }
  }

  /// Remove a product entirely from the cart.
  void removeProduct(String productId) {
    state = state.where((ci) => ci.product.id != productId).toList();
  }

  /// Increment quantity of a product already in the cart.
  void incrementQuantity(String productId) {
    state = [
      for (final ci in state)
        if (ci.product.id == productId)
          ci.copyWith(quantity: ci.quantity + 1)
        else
          ci,
    ];
  }

  /// Decrement quantity; removes the item if quantity reaches 0.
  void decrementQuantity(String productId) {
    state = [
      for (final ci in state)
        if (ci.product.id == productId)
          if (ci.quantity > 1) ci.copyWith(quantity: ci.quantity - 1)
          // else: skip (effectively removing it)
        else
          ci,
    ];
    // Handle the case where item was removed (quantity was 1)
    state = state.where((ci) => ci.quantity > 0).toList();
  }

  /// Clear the entire cart.
  void clear() => state = [];
}

final cartProvider = StateNotifierProvider<CartNotifier, List<CartItem>>(
  (_) => CartNotifier(),
);

/// Total price of all items in the cart.
final cartTotalProvider = Provider<double>((ref) {
  final items = ref.watch(cartProvider);
  return items.fold<double>(0, (sum, ci) => sum + ci.subtotal);
});

/// Total number of individual items in the cart.
final cartItemCountProvider = Provider<int>((ref) {
  final items = ref.watch(cartProvider);
  return items.fold<int>(0, (sum, ci) => sum + ci.quantity);
});

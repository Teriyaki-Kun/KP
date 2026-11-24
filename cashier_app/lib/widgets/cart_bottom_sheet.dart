import 'package:cashier_app/providers/cart_provider.dart';
import 'package:cashier_app/screens/checkout_screen.dart';
import 'package:cashier_app/utils/currency_formatter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A draggable bottom sheet showing current cart items with quantity controls.
class CartBottomSheet extends ConsumerWidget {
  const CartBottomSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final total = ref.watch(cartTotalProvider);
    final theme = Theme.of(context);

    if (cart.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.shopping_cart_outlined,
                size: 64, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(height: 16),
            const Text('Keranjang kosong'),
          ],
        ),
      );
    }

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.3,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, scrollController) => Column(
        children: [
          // Handle bar
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.onSurfaceVariant
                    .withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Keranjang', style: theme.textTheme.titleLarge),
                TextButton(
                  onPressed: () {
                    ref.read(cartProvider.notifier).clear();
                    Navigator.pop(context);
                  },
                  child: const Text('Hapus Semua'),
                ),
              ],
            ),
          ),
          const Divider(),

          // Cart items list
          Expanded(
            child: ListView.separated(
              controller: scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: cart.length,
              separatorBuilder: (_, _) =>
                  const Divider(height: 1),
              itemBuilder: (context, index) {
                final item = cart[index];
                return Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      // Product info
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.product.name,
                              style: theme.textTheme.bodyLarge,
                            ),
                            Text(
                              formatCurrency(
                                  item.product.price),
                              style:
                                  theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      // Quantity controls
                      IconButton(
                        icon: const Icon(
                            Icons.remove_circle_outline),
                        iconSize: 22,
                        onPressed: () => ref
                            .read(cartProvider.notifier)
                            .decrementQuantity(
                                item.product.id),
                      ),
                      SizedBox(
                        width: 28,
                        child: Text(
                          '${item.quantity}',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                            Icons.add_circle_outline),
                        iconSize: 22,
                        onPressed: () => ref
                            .read(cartProvider.notifier)
                            .incrementQuantity(
                                item.product.id),
                      ),
                      // Subtotal
                      SizedBox(
                        width: 90,
                        child: Text(
                          formatCurrency(item.subtotal),
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          // Total & checkout
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border:
                  Border(top: BorderSide(color: theme.dividerColor)),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Total',
                          style: theme.textTheme.titleMedium),
                      Text(
                        formatCurrency(total),
                        style:
                            theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              const CheckoutScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.payment),
                    label: const Text('Checkout'),
                    style: FilledButton.styleFrom(
                      minimumSize:
                          const Size(double.infinity, 48),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

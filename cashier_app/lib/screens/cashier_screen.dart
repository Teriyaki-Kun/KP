import 'package:cashier_app/providers/cart_provider.dart';
import 'package:cashier_app/providers/product_providers.dart';
import 'package:cashier_app/utils/currency_formatter.dart';
import 'package:cashier_app/widgets/category_tab_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../widgets/cart_bottom_sheet.dart';

class CashierScreen extends ConsumerWidget {
  const CashierScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesProvider);
    final products = ref.watch(filteredProductsProvider);
    final cartItemCount = ref.watch(cartItemCountProvider);
    final cartTotal = ref.watch(cartTotalProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Kasir')),
      body: Column(
        children: [
          const SizedBox(height: 12),

          // Category filter
          categories.when(
            data: (cats) => CategoryTabBar(
              categories: cats,
              selectedCategory: ref.watch(selectedCategoryProvider),
              onCategorySelected: (cat) =>
                  ref.read(selectedCategoryProvider.notifier).state = cat,
            ),
            loading: () => const SizedBox(height: 44),
            error: (_, _) => const SizedBox.shrink(),
          ),

          const SizedBox(height: 12),

          // Product grid
          Expanded(
            child: products.when(
              data: (productList) {
                if (productList.isEmpty) {
                  return const Center(
                    child: Text('Tidak ada produk tersedia'),
                  );
                }
                return GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 1.3,
                  ),
                  itemCount: productList.length,
                  itemBuilder: (context, index) {
                    final product = productList[index];
                    return _CashierProductTile(
                      name: product.name,
                      price: product.price,
                      category: product.category,
                      onTap: () {
                        ref.read(cartProvider.notifier).addProduct(product);
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              content: Text('${product.name} ditambahkan'),
                              duration: const Duration(seconds: 1),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                      },
                    );
                  },
                );
              },
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (error, _) =>
                  Center(child: Text('Error: $error')),
            ),
          ),
        ],
      ),

      // Cart summary bar
      bottomSheet: cartItemCount > 0
          ? Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 8,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: SafeArea(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$cartItemCount item',
                            style: theme.textTheme.bodySmall,
                          ),
                          Text(
                            formatCurrency(cartTotal),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: () => showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        useSafeArea: true,
                        builder: (_) => const CartBottomSheet(),
                      ),
                      icon: const Icon(Icons.shopping_cart),
                      label: const Text('Lihat Keranjang'),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }
}

// ── Compact product tile for POS grid ──────────────────────────────────

class _CashierProductTile extends StatelessWidget {
  const _CashierProductTile({
    required this.name,
    required this.price,
    required this.category,
    required this.onTap,
  });

  final String name;
  final double price;
  final String category;
  final VoidCallback onTap;

  static IconData _iconForCategory(String cat) {
    return switch (cat.toLowerCase()) {
      'food' => Icons.restaurant,
      'drinks' => Icons.local_drink,
      'snacks' => Icons.cookie,
      _ => Icons.storefront,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(_iconForCategory(category),
                      size: 20, color: colorScheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      name,
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w600),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    formatCurrency(price),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Icon(Icons.add_circle,
                      color: colorScheme.primary, size: 28),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

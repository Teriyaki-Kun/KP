import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/atk_constants.dart';
import '../models/product.dart';
import '../services/product_service.dart';

/// Filter status untuk halaman Produk & Stok.
enum InventoryStatusFilter {
  all('Semua'),
  active('Aktif'),
  lowStock('Menipis'),
  outOfStock('Habis'),
  inactive('Nonaktif');

  const InventoryStatusFilter(this.label);
  final String label;
}

/// Singleton [ProductService].
final productServiceProvider = Provider<ProductService>(
  (_) => ProductService(),
);

/// Sumber tunggal stream seluruh produk (aktif & nonaktif) dari Firestore.
final allProductsProvider = StreamProvider<List<Product>>((ref) {
  final service = ref.watch(productServiceProvider);
  return service.streamAllProducts();
});

/// Daftar kategori resmi ATK + kategori tambahan yang ada di database.
final categoriesProvider = Provider<AsyncValue<List<String>>>((ref) {
  final productsAsync = ref.watch(allProductsProvider);
  return productsAsync.whenData((products) {
    final extra = products
        .map((p) => p.category)
        .where((c) => c.isNotEmpty && !AtkConstants.categories.contains(c))
        .toSet()
        .toList()
      ..sort();
    return [...AtkConstants.categories, ...extra];
  });
});

// ── Filter Kasir (POS) ────────────────────────────────────────────────────

final cashierCategoryProvider = StateProvider<String>(
  (_) => AtkConstants.allCategory,
);

final cashierSearchProvider = StateProvider<String>((_) => '');

/// Daftar produk aktif yang sudah difilter untuk layar Kasir.
final cashierProductsProvider = Provider<AsyncValue<List<Product>>>((ref) {
  final productsAsync = ref.watch(allProductsProvider);
  final category = ref.watch(cashierCategoryProvider);
  final query = ref.watch(cashierSearchProvider).trim().toLowerCase();

  return productsAsync.whenData((products) {
    return products.where((p) {
      if (!p.isActive) return false;
      if (category != AtkConstants.allCategory && p.category != category) {
        return false;
      }
      if (query.isNotEmpty) {
        final matchName = p.name.toLowerCase().contains(query);
        final matchSku = p.sku.toLowerCase().contains(query);
        if (!matchName && !matchSku) return false;
      }
      return true;
    }).toList();
  });
});

// ── Filter Produk & Stok (Inventaris) ─────────────────────────────────────

final inventoryCategoryProvider = StateProvider<String>(
  (_) => AtkConstants.allCategory,
);

final inventorySearchProvider = StateProvider<String>((_) => '');

final inventoryStatusFilterProvider = StateProvider<InventoryStatusFilter>(
  (_) => InventoryStatusFilter.all,
);

/// Daftar produk (termasuk nonaktif) yang difilter untuk layar Produk & Stok.
final inventoryProductsProvider = Provider<AsyncValue<List<Product>>>((ref) {
  final productsAsync = ref.watch(allProductsProvider);
  final category = ref.watch(inventoryCategoryProvider);
  final statusFilter = ref.watch(inventoryStatusFilterProvider);
  final query = ref.watch(inventorySearchProvider).trim().toLowerCase();

  return productsAsync.whenData((products) {
    return products.where((p) {
      final matchesStatus = switch (statusFilter) {
        InventoryStatusFilter.all => true,
        InventoryStatusFilter.active => p.isActive,
        InventoryStatusFilter.lowStock => p.isActive && p.isLowStock,
        InventoryStatusFilter.outOfStock => p.isActive && p.isOutOfStock,
        InventoryStatusFilter.inactive => !p.isActive,
      };
      if (!matchesStatus) return false;

      if (category != AtkConstants.allCategory && p.category != category) {
        return false;
      }

      if (query.isNotEmpty) {
        final matchName = p.name.toLowerCase().contains(query);
        final matchSku = p.sku.toLowerCase().contains(query);
        if (!matchName && !matchSku) return false;
      }
      return true;
    }).toList();
  });
});

/// Daftar produk aktif yang stoknya menipis atau habis, urut dari stok terkecil.
final lowStockProductsProvider = Provider<AsyncValue<List<Product>>>((ref) {
  final productsAsync = ref.watch(allProductsProvider);
  return productsAsync.whenData((products) {
    final low = products.where((p) => p.isActive && p.needsRestock).toList()
      ..sort((a, b) => a.stock.compareTo(b.stock));
    return low;
  });
});

// ── Alias sementara untuk kompatibilitas layar sebelum Tahap 2 & 3 ────────

final selectedCategoryProvider = StateProvider<String>(
  (_) => AtkConstants.allCategory,
);

final filteredProductsProvider = Provider<AsyncValue<List<Product>>>((ref) {
  final productsAsync = ref.watch(allProductsProvider);
  final category = ref.watch(selectedCategoryProvider);

  return productsAsync.whenData((products) {
    return products.where((p) {
      if (!p.isActive) return false;
      if (category != AtkConstants.allCategory &&
          category != 'All' &&
          p.category != category) {
        return false;
      }
      return true;
    }).toList();
  });
});

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/product.dart';
import '../services/product_service.dart';

/// Singleton [ProductService] shared across the app.
final productServiceProvider = Provider<ProductService>((_) => ProductService());

/// Currently selected category filter for the catalog & cashier screens.
final selectedCategoryProvider = StateProvider<String>((_) => 'All');

/// Stream of all available categories derived from the products collection.
final categoriesProvider = StreamProvider<List<String>>((ref) {
  final service = ref.watch(productServiceProvider);
  return service.streamCategories();
});

/// Stream of products filtered by the selected category.
final filteredProductsProvider = StreamProvider<List<Product>>((ref) {
  final service = ref.watch(productServiceProvider);
  final category = ref.watch(selectedCategoryProvider);
  return service.streamProducts(category: category);
});

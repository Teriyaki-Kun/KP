import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product.dart';

class ProductService {
  ProductService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _productsRef =>
      _db.collection('products');

  /// Stream all available products, optionally filtered by category.
  Stream<List<Product>> streamProducts({String? category}) {
    Query<Map<String, dynamic>> query =
        _productsRef.where('isAvailable', isEqualTo: true).orderBy('name');

    if (category != null && category != 'All') {
      query = _productsRef
          .where('isAvailable', isEqualTo: true)
          .where('category', isEqualTo: category)
          .orderBy('name');
    }

    return query.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => Product.fromFirestore(doc)).toList();
    });
  }

  /// Stream all distinct categories from the products collection.
  Stream<List<String>> streamCategories() {
    return _productsRef.snapshots().map((snapshot) {
      final categories = snapshot.docs
          .map((doc) => (doc.data()['category'] as String?) ?? 'Other')
          .toSet()
          .toList()
        ..sort();
      return categories;
    });
  }

  /// Add a new product.
  Future<void> addProduct(Product product) async {
    await _productsRef.add(product.toFirestore());
  }

  /// Update an existing product.
  Future<void> updateProduct(Product product) async {
    await _productsRef.doc(product.id).update(product.toFirestore());
  }

  /// Delete a product.
  Future<void> deleteProduct(String id) async {
    await _productsRef.doc(id).delete();
  }

  /// Seed sample products for first-time setup.
  Future<void> seedSampleData() async {
    final existing = await _productsRef.limit(1).get();
    if (existing.docs.isNotEmpty) return;

    final samples = [
      Product(
        id: '',
        name: 'Nasi Goreng',
        price: 25000,
        category: 'Food',
        isAvailable: true,
      ),
      Product(
        id: '',
        name: 'Mie Goreng',
        price: 22000,
        category: 'Food',
        isAvailable: true,
      ),
      Product(
        id: '',
        name: 'Ayam Bakar',
        price: 35000,
        category: 'Food',
        isAvailable: true,
      ),
      Product(
        id: '',
        name: 'Es Teh Manis',
        price: 8000,
        category: 'Drinks',
        isAvailable: true,
      ),
      Product(
        id: '',
        name: 'Es Jeruk',
        price: 10000,
        category: 'Drinks',
        isAvailable: true,
      ),
      Product(
        id: '',
        name: 'Jus Alpukat',
        price: 18000,
        category: 'Drinks',
        isAvailable: true,
      ),
      Product(
        id: '',
        name: 'Keripik Singkong',
        price: 12000,
        category: 'Snacks',
        isAvailable: true,
      ),
      Product(
        id: '',
        name: 'Risoles',
        price: 7000,
        category: 'Snacks',
        isAvailable: true,
      ),
    ];

    final batch = _db.batch();
    for (final product in samples) {
      final ref = _productsRef.doc();
      batch.set(ref, product.toFirestore());
    }
    await batch.commit();
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import '../constants/atk_constants.dart';
import '../models/product.dart';

class ProductService {
  ProductService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _productsRef =>
      _db.collection('products');

  /// Stream seluruh produk (aktif maupun nonaktif) diurutkan berdasarkan nama.
  /// Filter kategori, pencarian, status, dan stok dilakukan di sisi klien
  /// untuk menghindari kebutuhan composite index manual di Firestore.
  Stream<List<Product>> streamAllProducts() {
    return _productsRef.orderBy('name').snapshots().map(
          (snapshot) => snapshot.docs.map(Product.fromFirestore).toList(),
        );
  }

  /// Kompatibilitas sementara untuk layar lama sebelum Tahap 2/3 selesai.
  Stream<List<Product>> streamProducts({String? category}) {
    return streamAllProducts().map((products) {
      return products.where((p) {
        if (!p.isActive) return false;
        if (category != null &&
            category != AtkConstants.allCategory &&
            category != 'All' &&
            p.category != category) {
          return false;
        }
        return true;
      }).toList();
    });
  }

  /// Stream daftar kategori unik dari koleksi produk.
  Stream<List<String>> streamCategories() {
    return streamAllProducts().map((products) {
      final dynamicCategories = products
          .map((p) => p.category)
          .where((c) => c.isNotEmpty)
          .toSet();
      final combined = <String>[
        ...AtkConstants.categories,
        ...dynamicCategories
            .where((c) => !AtkConstants.categories.contains(c))
            .toList()
          ..sort(),
      ];
      return combined;
    });
  }

  /// Tambah produk baru.
  Future<void> addProduct(Product product) async {
    await _productsRef.add(product.toFirestore());
  }

  /// Perbarui produk yang sudah ada.
  Future<void> updateProduct(Product product) async {
    await _productsRef.doc(product.id).update(product.toFirestore());
  }

  /// Hapus produk berdasarkan ID.
  Future<void> deleteProduct(String id) async {
    await _productsRef.doc(id).delete();
  }

  /// Tambah atau kurangi stok secara atomik (restok cepat).
  Future<void> adjustStock(String productId, int delta) async {
    final docRef = _productsRef.doc(productId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      if (!snap.exists) {
        throw StateError('Produk tidak ditemukan.');
      }
      final current =
          ((snap.data()?['stock'] ?? snap.data()?['stok']) as num?)?.toInt() ??
              0;
      final nextStock = (current + delta) < 0 ? 0 : (current + delta);
      tx.update(docRef, {
        'stock': nextStock,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  /// Atur stok ke nilai tertentu secara langsung.
  Future<void> setStock(String productId, int newStock) async {
    await _productsRef.doc(productId).update({
      'stock': newStock < 0 ? 0 : newStock,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Muat 12 data contoh barang ATK realistis jika katalog masih kosong.
  Future<int> seedSampleAtkData() async {
    final existing = await _productsRef.limit(1).get();
    if (existing.docs.isNotEmpty) return 0;

    const samples = [
      Product(
        id: '',
        sku: 'ATK-001',
        name: 'Pulpen Standard AE7 Hitam',
        category: 'Alat Tulis',
        unit: 'pcs',
        price: 3000,
        stock: 60,
        minStock: 10,
      ),
      Product(
        id: '',
        sku: 'ATK-002',
        name: 'Pensil 2B Faber-Castell',
        category: 'Alat Tulis',
        unit: 'pcs',
        price: 5500,
        stock: 40,
        minStock: 10,
      ),
      Product(
        id: '',
        sku: 'ATK-003',
        name: 'Spidol Whiteboard Snowman Hitam',
        category: 'Alat Tulis',
        unit: 'pcs',
        price: 9500,
        stock: 4,
        minStock: 5,
      ),
      Product(
        id: '',
        sku: 'ATK-004',
        name: 'Tip-X Kertas Joyko CT-522',
        category: 'Alat Tulis',
        unit: 'pcs',
        price: 8500,
        stock: 25,
        minStock: 5,
      ),
      Product(
        id: '',
        sku: 'ATK-005',
        name: 'Kertas HVS A4 70gr Sinar Dunia',
        category: 'Kertas & Buku',
        unit: 'rim',
        price: 52000,
        stock: 15,
        minStock: 5,
      ),
      Product(
        id: '',
        sku: 'ATK-006',
        name: 'Kertas HVS F4 70gr Sinar Dunia',
        category: 'Kertas & Buku',
        unit: 'rim',
        price: 58000,
        stock: 3,
        minStock: 5,
      ),
      Product(
        id: '',
        sku: 'ATK-007',
        name: 'Buku Tulis Sidu 38 Lembar',
        category: 'Kertas & Buku',
        unit: 'pcs',
        price: 4500,
        stock: 50,
        minStock: 10,
      ),
      Product(
        id: '',
        sku: 'ATK-008',
        name: 'Stapler Joyko HD-10',
        category: 'Perlengkapan Kantor',
        unit: 'pcs',
        price: 14000,
        stock: 18,
        minStock: 5,
      ),
      Product(
        id: '',
        sku: 'ATK-009',
        name: 'Isi Staples No. 10 Joyko',
        category: 'Perlengkapan Kantor',
        unit: 'box',
        price: 3500,
        stock: 45,
        minStock: 10,
      ),
      Product(
        id: '',
        sku: 'ATK-010',
        name: 'Map Snelhecter Plastik F4',
        category: 'Map & Arsip',
        unit: 'pcs',
        price: 3500,
        stock: 35,
        minStock: 10,
      ),
      Product(
        id: '',
        sku: 'ATK-011',
        name: 'Lakban Bening 48mm Daimaru',
        category: 'Perekat & Gunting',
        unit: 'roll',
        price: 12000,
        stock: 24,
        minStock: 5,
      ),
      Product(
        id: '',
        sku: 'ATK-012',
        name: 'Gunting Kertas Joyko SC-838',
        category: 'Perekat & Gunting',
        unit: 'pcs',
        price: 13000,
        stock: 16,
        minStock: 5,
      ),
    ];

    final batch = _db.batch();
    for (final product in samples) {
      batch.set(_productsRef.doc(), product.toFirestore());
    }
    await batch.commit();
    return samples.length;
  }

  /// Alias kompatibilitas sementara untuk layar lama.
  Future<void> seedSampleData() async {
    await seedSampleAtkData();
  }
}

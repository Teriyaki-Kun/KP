import 'package:cloud_firestore/cloud_firestore.dart';

class Product {
  final String id;
  final String name;
  final String sku;
  final String category;
  final String unit;
  final double price;
  final int stock;
  final int minStock;
  final bool isActive;
  final String? imageUrl;
  final DateTime? updatedAt;

  const Product({
    required this.id,
    required this.name,
    this.sku = '',
    required this.category,
    this.unit = 'pcs',
    required this.price,
    this.stock = 0,
    this.minStock = 5,
    this.isActive = true,
    this.imageUrl,
    this.updatedAt,
  });

  /// Produk habis (stok 0 atau kurang).
  bool get isOutOfStock => stock <= 0;

  /// Produk masih ada tetapi berada pada atau di bawah batas menipis.
  bool get isLowStock => stock > 0 && stock <= minStock;

  /// Produk perlu restok (menipis atau habis).
  bool get needsRestock => stock <= minStock;

  bool get isAvailable => isActive;

  factory Product.fromMap(String id, Map<String, dynamic> data) {
    final rawUpdated = data['updatedAt'];
    DateTime? parsedUpdated;
    if (rawUpdated is Timestamp) {
      parsedUpdated = rawUpdated.toDate();
    } else if (rawUpdated is DateTime) {
      parsedUpdated = rawUpdated;
    }

    return Product(
      id: id,
      name: ((data['name'] ?? data['nama']) as String? ?? '').trim(),
      sku: (data['sku'] as String? ?? '').trim(),
      category: ((data['category'] ?? data['kategori']) as String? ?? 'Lainnya')
          .trim(),
      unit: ((data['unit'] ?? data['satuan']) as String? ?? 'pcs').trim(),
      price: ((data['price'] ?? data['harga']) as num?)?.toDouble() ?? 0.0,
      stock: ((data['stock'] ?? data['stok']) as num?)?.toInt() ?? 0,
      minStock: (data['minStock'] as num?)?.toInt() ?? 5,
      isActive: (data['isActive'] ?? data['isAvailable']) as bool? ?? true,
      imageUrl: data['imageUrl'] as String?,
      updatedAt: parsedUpdated,
    );
  }

  factory Product.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return Product.fromMap(doc.id, data);
  }

  Map<String, dynamic> toFirestore({bool useServerTimestamp = true}) {
    return {
      'name': name.trim(),
      'sku': sku.trim(),
      'category': category.trim(),
      'unit': unit.trim().isEmpty ? 'pcs' : unit.trim(),
      'price': price,
      'stock': stock < 0 ? 0 : stock,
      'minStock': minStock < 0 ? 0 : minStock,
      'isActive': isActive,
      'imageUrl': (imageUrl == null || imageUrl!.trim().isEmpty)
          ? null
          : imageUrl!.trim(),
      if (useServerTimestamp) 'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Product copyWith({
    String? id,
    String? name,
    String? sku,
    String? category,
    String? unit,
    double? price,
    int? stock,
    int? minStock,
    bool? isActive,
    bool? isAvailable,
    String? imageUrl,
    bool clearImageUrl = false,
    DateTime? updatedAt,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      sku: sku ?? this.sku,
      category: category ?? this.category,
      unit: unit ?? this.unit,
      price: price ?? this.price,
      stock: stock ?? this.stock,
      minStock: minStock ?? this.minStock,
      isActive: isActive ?? isAvailable ?? this.isActive,
      imageUrl: clearImageUrl ? null : (imageUrl ?? this.imageUrl),
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Product &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          sku == other.sku &&
          category == other.category &&
          unit == other.unit &&
          price == other.price &&
          stock == other.stock &&
          minStock == other.minStock &&
          isActive == other.isActive &&
          imageUrl == other.imageUrl;

  @override
  int get hashCode => Object.hash(
    id,
    name,
    sku,
    category,
    unit,
    price,
    stock,
    minStock,
    isActive,
    imageUrl,
  );

  @override
  String toString() =>
      'Product(id: $id, sku: $sku, name: $name, price: $price, stock: $stock $unit)';
}

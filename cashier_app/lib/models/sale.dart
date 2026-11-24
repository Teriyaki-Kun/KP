import 'package:cloud_firestore/cloud_firestore.dart';

/// A single line item within a sale.
class SaleItem {
  final String productName;
  final double price;
  final int quantity;
  final double subtotal;

  const SaleItem({
    required this.productName,
    required this.price,
    required this.quantity,
    required this.subtotal,
  });

  factory SaleItem.fromMap(Map<String, dynamic> map) {
    return SaleItem(
      productName: map['name'] as String? ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0,
      quantity: (map['qty'] as num?)?.toInt() ?? 1,
      subtotal: (map['subtotal'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': productName,
      'price': price,
      'qty': quantity,
      'subtotal': subtotal,
    };
  }
}

/// A completed sale / transaction.
class Sale {
  final String id;
  final List<SaleItem> items;
  final double total;
  final DateTime timestamp;
  final String paymentMethod;

  const Sale({
    required this.id,
    required this.items,
    required this.total,
    required this.timestamp,
    required this.paymentMethod,
  });

  factory Sale.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final rawItems = data['items'] as List<dynamic>? ?? [];

    return Sale(
      id: doc.id,
      items: rawItems
          .map((e) => SaleItem.fromMap(e as Map<String, dynamic>))
          .toList(),
      total: (data['total'] as num?)?.toDouble() ?? 0,
      timestamp: (data['waktu'] as Timestamp?)?.toDate() ?? DateTime.now(),
      paymentMethod: data['metodeBayar'] as String? ?? '-',
    );
  }
}

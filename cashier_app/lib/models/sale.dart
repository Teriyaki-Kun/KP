import 'package:cloud_firestore/cloud_firestore.dart';

/// Satu baris item di dalam transaksi penjualan.
class SaleItem {
  final String productId;
  final String productName;
  final String sku;
  final String unit;
  final double price;
  final int quantity;
  final double subtotal;

  const SaleItem({
    this.productId = '',
    required this.productName,
    this.sku = '',
    this.unit = 'pcs',
    required this.price,
    required this.quantity,
    required this.subtotal,
  });

  factory SaleItem.fromMap(Map<String, dynamic> map) {
    final price = (map['price'] as num?)?.toDouble() ?? 0;
    final qty = (map['qty'] as num?)?.toInt() ?? 1;
    final subtotal = (map['subtotal'] as num?)?.toDouble() ?? (price * qty);

    return SaleItem(
      productId: map['productId'] as String? ?? '',
      productName: (map['name'] ?? map['nama']) as String? ?? '',
      sku: map['sku'] as String? ?? '',
      unit: (map['unit'] ?? map['satuan']) as String? ?? 'pcs',
      price: price,
      quantity: qty,
      subtotal: subtotal,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'name': productName,
      'sku': sku,
      'unit': unit,
      'price': price,
      'qty': quantity,
      'subtotal': subtotal,
    };
  }
}

/// Dokumen transaksi penjualan selesai / dibatalkan.
class Sale {
  static const String statusCompleted = 'completed';
  static const String statusCancelled = 'cancelled';

  final String id;
  final String receiptNumber;
  final List<SaleItem> items;
  final double subtotal;
  final double discount;
  final double total;
  final double paidAmount;
  final double changeAmount;
  final String paymentMethod;
  final String note;
  final String status;
  final DateTime createdAt;

  const Sale({
    required this.id,
    required this.receiptNumber,
    required this.items,
    required this.subtotal,
    this.discount = 0,
    required this.total,
    required this.paidAmount,
    this.changeAmount = 0,
    required this.paymentMethod,
    this.note = '',
    this.status = statusCompleted,
    required this.createdAt,
  });

  bool get isCancelled => status == statusCancelled;

  int get totalQuantity =>
      items.fold<int>(0, (acc, item) => acc + item.quantity);

  /// Alias sementara untuk kompatibilitas kode lama.
  DateTime get timestamp => createdAt;

  factory Sale.fromMap(String id, Map<String, dynamic> data) {
    final rawItems = data['items'] as List<dynamic>? ?? const [];
    final items = rawItems
        .whereType<Map<String, dynamic>>()
        .map(SaleItem.fromMap)
        .toList();

    final total = (data['total'] as num?)?.toDouble() ?? 0;
    final subtotal = (data['subtotal'] as num?)?.toDouble() ?? total;
    final discount = (data['discount'] as num?)?.toDouble() ?? 0;
    final paidAmount = (data['paidAmount'] as num?)?.toDouble() ?? total;
    final changeAmount = (data['changeAmount'] as num?)?.toDouble() ??
        ((paidAmount - total) > 0 ? (paidAmount - total) : 0);

    final rawTime = data['createdAt'] ?? data['waktu'];
    final DateTime createdAt;
    if (rawTime is Timestamp) {
      createdAt = rawTime.toDate();
    } else if (rawTime is DateTime) {
      createdAt = rawTime;
    } else {
      createdAt = DateTime.now();
    }

    final rawMethod = (data['paymentMethod'] ?? data['metodeBayar']) as String?;
    final paymentMethod = switch (rawMethod?.toLowerCase()) {
      'cash' => 'Tunai',
      null || '' => 'Tunai',
      _ => rawMethod!,
    };

    final fallbackReceipt =
        id.length >= 6 ? 'TRX-${id.substring(0, 6).toUpperCase()}' : 'TRX-$id';

    return Sale(
      id: id,
      receiptNumber: (data['receiptNumber'] as String?)?.isNotEmpty == true
          ? data['receiptNumber'] as String
          : fallbackReceipt,
      items: items,
      subtotal: subtotal,
      discount: discount,
      total: total,
      paidAmount: paidAmount,
      changeAmount: changeAmount,
      paymentMethod: paymentMethod,
      note: (data['note'] as String? ?? '').trim(),
      status: (data['status'] as String?) ?? statusCompleted,
      createdAt: createdAt,
    );
  }

  factory Sale.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return Sale.fromMap(doc.id, data);
  }

  Map<String, dynamic> toFirestore() {
    return {
      'receiptNumber': receiptNumber,
      'items': items.map((e) => e.toMap()).toList(),
      'subtotal': subtotal,
      'discount': discount,
      'total': total,
      'paidAmount': paidAmount,
      'changeAmount': changeAmount,
      'paymentMethod': paymentMethod,
      'note': note.trim(),
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}

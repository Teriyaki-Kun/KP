import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../models/cart_item.dart';

/// Records completed sales and updates daily / monthly summary documents.
class SaleService {
  SaleService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  static final _dayFmt = DateFormat('yyyy-MM-dd');
  static final _monthFmt = DateFormat('yyyy-MM');

  /// Atomically record a sale, increment daily & monthly summaries.
  Future<void> recordSale({
    required List<CartItem> items,
    required String paymentMethod,
  }) async {
    final now = DateTime.now();
    final total = items.fold<double>(0, (acc, ci) => acc + ci.subtotal);

    final saleData = <String, dynamic>{
      'items': [
        for (final ci in items)
          {
            'name': ci.product.name,
            'price': ci.product.price,
            'qty': ci.quantity,
            'subtotal': ci.subtotal,
          },
      ],
      'total': total,
      'waktu': Timestamp.fromDate(now),
      'metodeBayar': paymentMethod,
    };

    final dailyId = _dayFmt.format(now);
    final monthlyId = _monthFmt.format(now);

    final batch = _db.batch();

    // 1. Create the sale document.
    batch.set(_db.collection('sales').doc(), saleData);

    // 2. Increment daily summary.
    final dailyRef = _db.collection('summaries_daily').doc(dailyId);
    batch.set(
      dailyRef,
      {
        'totalPenjualan': FieldValue.increment(total),
        'jumlahTransaksi': FieldValue.increment(1),
      },
      SetOptions(merge: true),
    );

    // 3. Increment monthly summary.
    final monthlyRef = _db.collection('summaries_monthly').doc(monthlyId);
    batch.set(
      monthlyRef,
      {
        'totalPenjualan': FieldValue.increment(total),
        'jumlahTransaksi': FieldValue.increment(1),
      },
      SetOptions(merge: true),
    );

    await batch.commit();
  }

  /// Stream all sales for a specific date, most recent first.
  Stream<List<DocumentSnapshot<Map<String, dynamic>>>> streamSalesForDate(
    DateTime date,
  ) {
    final start = DateTime(date.year, date.month, date.day);
    final end = start.add(const Duration(days: 1));

    return _db
        .collection('sales')
        .where('waktu', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('waktu', isLessThan: Timestamp.fromDate(end))
        .orderBy('waktu', descending: true)
        .snapshots()
        .map((s) => s.docs);
  }
}

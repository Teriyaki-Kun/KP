import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../models/cart_item.dart';
import '../models/sale.dart';

/// Layanan pencatatan transaksi penjualan & pembatalan (void) secara atomik.
class SaleService {
  SaleService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  static final _dayFmt = DateFormat('yyyy-MM-dd');
  static final _monthFmt = DateFormat('yyyy-MM');
  static final _receiptFmt = DateFormat('yyyyMMdd-HHmmss');

  static String generateReceiptNumber(DateTime now) {
    return 'TRX-${_receiptFmt.format(now)}';
  }

  /// Mencatat penjualan secara atomik:
  /// 1. Memvalidasi & mengurangi stok setiap barang di Firestore.
  /// 2. Menyimpan dokumen `sales`.
  /// 3. Memperbarui ringkasan `summaries_daily` & `summaries_monthly`.
  Future<Sale> recordSale({
    required List<CartItem> items,
    required String paymentMethod,
    double discount = 0,
    double? paidAmount,
    String note = '',
  }) async {
    if (items.isEmpty) {
      throw StateError('Keranjang belanja masih kosong.');
    }

    final now = DateTime.now();
    final subtotal = items.fold<double>(0, (acc, ci) => acc + ci.subtotal);
    final sanitizedDiscount = discount.clamp(0.0, subtotal).toDouble();
    final total = subtotal - sanitizedDiscount;
    final actualPaid = paidAmount ?? total;

    if (actualPaid < total) {
      throw StateError('Nominal uang diterima kurang dari total belanja.');
    }

    final change = actualPaid - total;
    final receiptNumber = generateReceiptNumber(now);
    final dailyId = _dayFmt.format(now);
    final monthlyId = _monthFmt.format(now);

    final saleRef = _db.collection('sales').doc();
    final saleItems = [
      for (final ci in items)
        SaleItem(
          productId: ci.product.id,
          productName: ci.product.name,
          sku: ci.product.sku,
          unit: ci.product.unit,
          price: ci.product.price,
          quantity: ci.quantity,
          subtotal: ci.subtotal,
        ),
    ];

    final sale = Sale(
      id: saleRef.id,
      receiptNumber: receiptNumber,
      items: saleItems,
      subtotal: subtotal,
      discount: sanitizedDiscount,
      total: total,
      paidAmount: actualPaid,
      changeAmount: change,
      paymentMethod: paymentMethod,
      note: note.trim(),
      status: Sale.statusCompleted,
      createdAt: now,
    );

    await _db.runTransaction((tx) async {
      // 1. Baca semua dokumen produk terlebih dahulu (aturan transaksi Firestore).
      final productRefs = <DocumentReference<Map<String, dynamic>>>[];
      final currentStocks = <int>[];

      for (final ci in items) {
        final ref = _db.collection('products').doc(ci.product.id);
        final snap = await tx.get(ref);
        if (!snap.exists) {
          throw StateError('Barang "${ci.product.name}" tidak ditemukan.');
        }
        final data = snap.data() ?? {};
        final stock = ((data['stock'] ?? data['stok']) as num?)?.toInt() ?? 0;
        if (stock < ci.quantity) {
          throw StateError(
            'Stok "${ci.product.name}" tidak cukup (sisa $stock ${ci.product.unit}).',
          );
        }
        productRefs.add(ref);
        currentStocks.add(stock);
      }

      // 2. Kurangi stok masing-masing produk.
      for (var i = 0; i < items.length; i++) {
        tx.update(productRefs[i], {
          'stock': currentStocks[i] - items[i].quantity,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      // 3. Simpan dokumen transaksi.
      tx.set(saleRef, sale.toFirestore());

      // 4. Perbarui ringkasan harian & bulanan.
      final dailyRef = _db.collection('summaries_daily').doc(dailyId);
      tx.set(
        dailyRef,
        {
          'totalPenjualan': FieldValue.increment(total),
          'jumlahTransaksi': FieldValue.increment(1),
        },
        SetOptions(merge: true),
      );

      final monthlyRef = _db.collection('summaries_monthly').doc(monthlyId);
      tx.set(
        monthlyRef,
        {
          'totalPenjualan': FieldValue.increment(total),
          'jumlahTransaksi': FieldValue.increment(1),
        },
        SetOptions(merge: true),
      );
    });

    return sale;
  }

  /// Membatalkan (void) transaksi secara atomik:
  /// menandai status `cancelled`, mengembalikan stok produk,
  /// dan mengurangi ringkasan harian & bulanan.
  Future<void> voidSale(Sale sale) async {
    if (sale.isCancelled) return;

    final saleRef = _db.collection('sales').doc(sale.id);
    final dailyId = _dayFmt.format(sale.createdAt);
    final monthlyId = _monthFmt.format(sale.createdAt);

    await _db.runTransaction((tx) async {
      // 1. Baca transaksi & produk yang terkait.
      final saleSnap = await tx.get(saleRef);
      if (!saleSnap.exists) {
        throw StateError('Transaksi tidak ditemukan.');
      }
      if (saleSnap.data()?['status'] == Sale.statusCancelled) {
        return;
      }

      final productUpdates =
          <(DocumentReference<Map<String, dynamic>>, int)>[];
      for (final item in sale.items) {
        if (item.productId.isEmpty) continue;
        final prodRef = _db.collection('products').doc(item.productId);
        final prodSnap = await tx.get(prodRef);
        if (prodSnap.exists) {
          final current =
              ((prodSnap.data()?['stock'] ?? prodSnap.data()?['stok']) as num?)
                      ?.toInt() ??
                  0;
          productUpdates.add((prodRef, current + item.quantity));
        }
      }

      // 2. Tandai transaksi dibatalkan.
      tx.update(saleRef, {
        'status': Sale.statusCancelled,
        'cancelledAt': FieldValue.serverTimestamp(),
      });

      // 3. Kembalikan stok barang.
      for (final (prodRef, restoredStock) in productUpdates) {
        tx.update(prodRef, {
          'stock': restoredStock,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      // 4. Kurangi ringkasan harian & bulanan.
      final dailyRef = _db.collection('summaries_daily').doc(dailyId);
      tx.set(
        dailyRef,
        {
          'totalPenjualan': FieldValue.increment(-sale.total),
          'jumlahTransaksi': FieldValue.increment(-1),
        },
        SetOptions(merge: true),
      );

      final monthlyRef = _db.collection('summaries_monthly').doc(monthlyId);
      tx.set(
        monthlyRef,
        {
          'totalPenjualan': FieldValue.increment(-sale.total),
          'jumlahTransaksi': FieldValue.increment(-1),
        },
        SetOptions(merge: true),
      );
    });
  }

  /// Stream transaksi dalam rentang tanggal (hanya filter & sort di field `createdAt`).
  Stream<List<Sale>> streamSalesByRange(DateTime start, DateTime end) {
    return _db
        .collection('sales')
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('createdAt', isLessThan: Timestamp.fromDate(end))
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(Sale.fromFirestore).toList());
  }

  /// Stream beberapa transaksi terbaru.
  Stream<List<Sale>> streamRecentSales({int limit = 5}) {
    return _db
        .collection('sales')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs.map(Sale.fromFirestore).toList());
  }
}

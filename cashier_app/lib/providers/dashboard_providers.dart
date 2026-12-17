import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/dashboard_summary.dart';
import '../models/sale.dart';
import '../services/sale_service.dart';

final _db = FirebaseFirestore.instance;

typedef ChartData = List<MapEntry<String, int>>;

/// Pilihan rentang waktu untuk halaman Riwayat Transaksi.
enum HistoryPeriod {
  today('Hari Ini'),
  last7Days('7 Hari'),
  thisMonth('Bulan Ini'),
  customDate('Pilih Tanggal');

  const HistoryPeriod(this.label);
  final String label;
}

final saleServiceProvider = Provider<SaleService>((_) => SaleService());

final todayProvider = StreamProvider.autoDispose<Summary>((ref) {
  final id = DateFormat('yyyy-MM-dd').format(DateTime.now());
  return _db
      .collection('summaries_daily')
      .doc(id)
      .snapshots()
      .map((s) => Summary.fromMap(s.data()));
});

final monthProvider = StreamProvider.autoDispose<Summary>((ref) {
  final id = DateFormat('yyyy-MM').format(DateTime.now());
  return _db
      .collection('summaries_monthly')
      .doc(id)
      .snapshots()
      .map((s) => Summary.fromMap(s.data()));
});

/// Penjualan 7 hari terakhir. Hari tanpa transaksi diisi 0.
final weeklyProvider = StreamProvider<ChartData>((ref) {
  final now = DateTime.now();
  final days = [
    for (var i = 6; i >= 0; i--) DateTime(now.year, now.month, now.day - i),
  ];
  final idFmt = DateFormat('yyyy-MM-dd');
  final labelFmt = DateFormat('E', 'id_ID');
  final ids = days.map(idFmt.format).toList();

  return _db
      .collection('summaries_daily')
      .where(FieldPath.documentId, whereIn: ids)
      .snapshots()
      .map((snap) {
        final byId = {
          for (final d in snap.docs) d.id: Summary.fromMap(d.data()).total,
        };
        return [
          for (var i = 0; i < days.length; i++)
            MapEntry(labelFmt.format(days[i]), byId[ids[i]] ?? 0),
        ];
      });
});

/// Pendapatan 6 bulan terakhir. Bulan tanpa transaksi diisi 0.
final monthlyProvider = StreamProvider<ChartData>((ref) {
  final now = DateTime.now();
  final months = [
    for (var i = 5; i >= 0; i--) DateTime(now.year, now.month - i, 1),
  ];
  final idFmt = DateFormat('yyyy-MM');
  final labelFmt = DateFormat('MMM', 'id_ID');
  final ids = months.map(idFmt.format).toList();

  return _db
      .collection('summaries_monthly')
      .where(FieldPath.documentId, whereIn: ids)
      .snapshots()
      .map((snap) {
        final byId = {
          for (final d in snap.docs) d.id: Summary.fromMap(d.data()).total,
        };
        return [
          for (var i = 0; i < months.length; i++)
            MapEntry(labelFmt.format(months[i]), byId[ids[i]] ?? 0),
        ];
      });
});

/// 5 transaksi terbaru bertipe kuat [Sale].
final recentSalesProvider = StreamProvider.autoDispose<List<Sale>>((ref) {
  final service = ref.watch(saleServiceProvider);
  return service.streamRecentSales(limit: 5);
});

/// Transaksi hari ini bertipe kuat [Sale].
final salesTodayProvider = StreamProvider.autoDispose<List<Sale>>((ref) {
  final service = ref.watch(saleServiceProvider);
  final now = DateTime.now();
  final start = DateTime(now.year, now.month, now.day);
  final end = start.add(const Duration(days: 1));
  return service.streamSalesByRange(start, end);
});

// ── Filter Riwayat Transaksi ──────────────────────────────────────────────

final historyPeriodProvider = StateProvider<HistoryPeriod>(
  (_) => HistoryPeriod.today,
);

final historyCustomDateProvider = StateProvider<DateTime>((_) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
});

final historyDateRangeProvider = Provider<(DateTime, DateTime)>((ref) {
  final period = ref.watch(historyPeriodProvider);
  final customDate = ref.watch(historyCustomDateProvider);
  final now = DateTime.now();
  final todayStart = DateTime(now.year, now.month, now.day);

  return switch (period) {
    HistoryPeriod.today => (todayStart, todayStart.add(const Duration(days: 1))),
    HistoryPeriod.last7Days => (
        todayStart.subtract(const Duration(days: 6)),
        todayStart.add(const Duration(days: 1)),
      ),
    HistoryPeriod.thisMonth => (
        DateTime(now.year, now.month, 1),
        DateTime(now.year, now.month + 1, 1),
      ),
    HistoryPeriod.customDate => (
        DateTime(customDate.year, customDate.month, customDate.day),
        DateTime(customDate.year, customDate.month, customDate.day + 1),
      ),
  };
});

final historySalesProvider = StreamProvider.autoDispose<List<Sale>>((ref) {
  final service = ref.watch(saleServiceProvider);
  final (start, end) = ref.watch(historyDateRangeProvider);
  return service.streamSalesByRange(start, end);
});

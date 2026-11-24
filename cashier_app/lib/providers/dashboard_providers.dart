import 'package:cashier_app/models/dashboard_summary.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

final _db = FirebaseFirestore.instance;

typedef ChartData = List<MapEntry<String, int>>;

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
/// Uses keepAlive so chart data is not re-fetched on every navigation.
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
/// Uses keepAlive so chart data is not re-fetched on every navigation.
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

final recentSalesProvider =
    StreamProvider.autoDispose<
      List<QueryDocumentSnapshot<Map<String, dynamic>>>
    >((ref) {
      return _db
          .collection('sales')
          .orderBy('waktu', descending: true)
          .limit(5)
          .snapshots()
          .map((s) => s.docs);
    });

final salesTodayProvider =
    StreamProvider.autoDispose<
      List<QueryDocumentSnapshot<Map<String, dynamic>>>
    >((ref) {
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      final startOfTomorrow = startOfDay.add(const Duration(days: 1));

      return _db
          .collection('sales')
          .where(
            'waktu',
            isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay),
          )
          .where('waktu', isLessThan: Timestamp.fromDate(startOfTomorrow))
          .orderBy('waktu', descending: true)
          .snapshots()
          .map((snapshot) => snapshot.docs);
    });

final lowStockProvider =
    StreamProvider.autoDispose<
      List<QueryDocumentSnapshot<Map<String, dynamic>>>
    >((ref) {
      return _db
          .collection('products')
          .where('stokMenipis', isEqualTo: true)
          .limit(5)
          .snapshots()
          .map((s) => s.docs);
    });

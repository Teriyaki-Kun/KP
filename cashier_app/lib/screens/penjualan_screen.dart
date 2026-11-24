import 'package:cashier_app/providers/dashboard_providers.dart';
import 'package:cashier_app/utils/currency_formatter.dart';
import 'package:cashier_app/widgets/dashboard_widgets.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class SalesTodayScreen extends ConsumerWidget {
  const SalesTodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sales = ref.watch(salesTodayProvider);
    final dateLabel = DateFormat(
      'EEEE, d MMMM yyyy',
      'id_ID',
    ).format(DateTime.now());

    return Scaffold(
      appBar: AppBar(title: const Text('Penjualan Hari Ini')),
      body: sales.when(
        loading: () =>
            const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
                'Gagal memuat penjualan hari ini: $error'),
          ),
        ),
        data: (docs) {
          final total = docs.fold<num>(
            0,
            (runningTotal, doc) =>
                runningTotal +
                ((doc.data()['total'] as num?) ?? 0),
          );

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        dateLabel,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        formatDashboardCurrency(total),
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(
                                fontWeight:
                                    FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text('${docs.length} transaksi'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Daftar Transaksi',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium,
              ),
              const SizedBox(height: 8),
              if (docs.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                        'Belum ada penjualan hari ini'),
                  ),
                )
              else
                Card(
                  child: Column(
                    children: [
                      for (var index = 0;
                          index < docs.length;
                          index++) ...[
                        _SaleTodayTile(
                            sale: docs[index]),
                        if (index < docs.length - 1)
                          const Divider(
                              height: 1, indent: 72),
                      ],
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _SaleTodayTile extends StatelessWidget {
  const _SaleTodayTile({required this.sale});

  final QueryDocumentSnapshot<Map<String, dynamic>> sale;

  @override
  Widget build(BuildContext context) {
    final data = sale.data();
    final rawTime = data['waktu'];
    final time = rawTime is Timestamp
        ? DateFormat('HH:mm', 'id_ID')
            .format(rawTime.toDate())
        : 'Waktu tidak tersedia';
    final paymentMethod = data['metodeBayar'];

    return ListTile(
      leading:
          const Icon(Icons.receipt_long, color: Colors.teal),
      title: Text(
          formatCurrency((data['total'] as num?) ?? 0)),
      subtitle: Text(
        [
          time,
          if (paymentMethod != null) '$paymentMethod',
        ].join(' • '),
      ),
    );
  }
}

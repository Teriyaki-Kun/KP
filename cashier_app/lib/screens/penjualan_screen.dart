import 'package:cashier_app/models/sale.dart';
import 'package:cashier_app/providers/dashboard_providers.dart';
import 'package:cashier_app/utils/currency_formatter.dart';
import 'package:cashier_app/widgets/dashboard_widgets.dart';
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
        data: (salesList) {
          final total = salesList.fold<double>(
            0,
            (runningTotal, sale) =>
                runningTotal + (sale.isCancelled ? 0 : sale.total),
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
                      Text('${salesList.length} transaksi'),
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
              if (salesList.isEmpty)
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
                          index < salesList.length;
                          index++) ...[
                        _SaleTodayTile(
                            sale: salesList[index]),
                        if (index < salesList.length - 1)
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

  final Sale sale;

  @override
  Widget build(BuildContext context) {
    final time = DateFormat('HH:mm', 'id_ID').format(sale.createdAt);

    return ListTile(
      leading: const Icon(Icons.receipt_long, color: Colors.teal),
      title: Text(formatCurrency(sale.total)),
      subtitle: Text('$time • ${sale.paymentMethod}'),
    );
  }
}

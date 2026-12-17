import 'package:cashier_app/providers/dashboard_providers.dart';
import 'package:cashier_app/providers/product_providers.dart';
import 'package:cashier_app/screens/penjualan_screen.dart';
import 'package:cashier_app/screens/sale_history_screen.dart';
import 'package:cashier_app/widgets/dashboard_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

String? _value<T>(AsyncValue<T> asyncValue, String Function(T) format) {
  return asyncValue.when(
    data: format,
    loading: () => null,
    error: (_, _) => '—',
  );
}

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    final month = ref.watch(monthProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.6,
            children: [
              StatCard(
                title: 'Penjualan Hari Ini',
                icon: Icons.point_of_sale,
                color: Colors.teal,
                value: _value(today, (summary) {
                  return formatDashboardCurrency(summary.total);
                }),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SalesTodayScreen(),
                    ),
                  );
                },
              ),
              StatCard(
                title: 'Transaksi Hari Ini',
                icon: Icons.receipt_long,
                color: Colors.indigo,
                value: _value(
                    today, (summary) => '${summary.transaksi}'),
              ),
              StatCard(
                title: 'Pendapatan Bulan Ini',
                icon: Icons.account_balance_wallet,
                color: Colors.orange,
                value: _value(month, (summary) {
                  return formatDashboardCurrency(summary.total);
                }),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ChartCard(
            title: 'Penjualan 7 Hari Terakhir',
            data: ref.watch(weeklyProvider),
            color: Colors.teal,
          ),
          const SizedBox(height: 16),
          ChartCard(
            title: 'Pendapatan 6 Bulan Terakhir',
            data: ref.watch(monthlyProvider),
            color: Colors.orange,
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Transaksi Terbaru',
                  style: theme.textTheme.titleMedium),
              TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const SaleHistoryScreen(),
                  ),
                ),
                child: const Text('Lihat Semua'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Card(
              child: RecentSalesWidget(
                  ref.watch(recentSalesProvider))),
          const SizedBox(height: 20),
          Text('Stok Menipis',
              style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
              child:
                  LowStockWidget(ref.watch(lowStockProductsProvider))),
        ],
      ),
    );
  }
}

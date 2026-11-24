import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cashier_app/providers/dashboard_providers.dart';
import 'package:cashier_app/utils/currency_formatter.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Backward-compatible alias used by dashboard_screen & penjualan_screen.
String formatDashboardCurrency(num value) => formatCurrency(value);

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.onTap,
  });

  final String title;
  final String? value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(icon, color: color, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.bodySmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              value == null
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        value!,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}

class ChartCard extends StatelessWidget {
  const ChartCard({
    super.key,
    required this.title,
    required this.data,
    required this.color,
  });

  final String title;
  final AsyncValue<ChartData> data;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            SizedBox(
              height: 180,
              child: data.when(
                data: (entries) =>
                    _BarChart(entries: entries, color: color),
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (error, _) =>
                    Center(child: Text('Gagal memuat: $error')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BarChart extends StatelessWidget {
  const _BarChart({required this.entries, required this.color});

  final ChartData entries;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final maxVal = entries.fold<int>(0, (max, entry) {
      return entry.value > max ? entry.value : max;
    });
    const hidden =
        AxisTitles(sideTitles: SideTitles(showTitles: false));

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: maxVal == 0 ? 1 : maxVal * 1.2,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          leftTitles: hidden,
          topTitles: hidden,
          rightTitles: hidden,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= entries.length) {
                  return const SizedBox();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    entries[index].key,
                    style: const TextStyle(fontSize: 11),
                  ),
                );
              },
            ),
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem:
                (group, groupIndex, rod, rodIndex) =>
                    BarTooltipItem(
                      formatCurrency(rod.toY),
                      const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
          ),
        ),
        barGroups: [
          for (var index = 0; index < entries.length; index++)
            BarChartGroupData(
              x: index,
              barRods: [
                BarChartRodData(
                  toY: entries[index].value.toDouble(),
                  width: 16,
                  color: color,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class RecentSalesWidget extends StatelessWidget {
  const RecentSalesWidget(this.sales, {super.key});

  final AsyncValue<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
      sales;

  @override
  Widget build(BuildContext context) {
    return sales.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Padding(
        padding: const EdgeInsets.all(16),
        child: Text('Gagal memuat: $error'),
      ),
      data: (docs) {
        if (docs.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Belum ada transaksi'),
          );
        }
        final timeFormat = DateFormat('d MMM, HH:mm', 'id_ID');
        return Column(
          children: [
            for (final doc in docs)
              ListTile(
                leading: const Icon(Icons.receipt_long),
                title: Text(
                  formatCurrency((doc['total'] as num?) ?? 0),
                ),
                subtitle: Text(
                  [
                    if (doc.data()['waktu'] is Timestamp)
                      timeFormat.format(
                          (doc['waktu'] as Timestamp).toDate()),
                    if (doc.data()['metodeBayar'] != null)
                      '${doc['metodeBayar']}',
                  ].join(' • '),
                ),
              ),
          ],
        );
      },
    );
  }
}

class LowStockWidget extends StatelessWidget {
  const LowStockWidget(this.items, {super.key});

  final AsyncValue<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
      items;

  @override
  Widget build(BuildContext context) {
    return items.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Padding(
        padding: const EdgeInsets.all(16),
        child: Text('Gagal memuat: $error'),
      ),
      data: (docs) {
        if (docs.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Semua stok aman'),
          );
        }
        return Column(
          children: [
            for (final doc in docs)
              ListTile(
                leading: const Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.amber,
                ),
                title: Text('${doc.data()['nama'] ?? '-'}'),
                trailing: Text(
                  'Sisa ${doc.data()['stok'] ?? 0} ${doc.data()['satuan'] ?? ''}',
                  style:
                      const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
          ],
        );
      },
    );
  }
}

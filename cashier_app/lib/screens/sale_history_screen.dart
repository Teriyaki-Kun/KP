import 'package:cashier_app/utils/currency_formatter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Displays the last 50 sales with expandable item details.
class SaleHistoryScreen extends StatelessWidget {
  const SaleHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Penjualan')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('sales')
            .orderBy('waktu', descending: true)
            .limit(50)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.receipt_long,
                      size: 64,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurfaceVariant
                          .withValues(alpha: 0.4)),
                  const SizedBox(height: 16),
                  const Text('Belum ada riwayat penjualan'),
                ],
              ),
            );
          }

          final timeFmt = DateFormat('d MMM yyyy, HH:mm', 'id_ID');

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final data = docs[index].data();
              final rawTime = data['waktu'];
              final time = rawTime is Timestamp
                  ? timeFmt.format(rawTime.toDate())
                  : '-';
              final total =
                  (data['total'] as num?)?.toDouble() ?? 0;
              final method =
                  data['metodeBayar'] as String? ?? '-';
              final items =
                  data['items'] as List<dynamic>? ?? [];

              return Card(
                child: ExpansionTile(
                  leading:
                      const Icon(Icons.receipt_long),
                  title: Text(formatCurrency(total)),
                  subtitle: Text('$time • $method'),
                  children: [
                    for (final item in items)
                      ListTile(
                        dense: true,
                        title: Text(
                          (item as Map<String, dynamic>)['name']
                                  as String? ??
                              '',
                        ),
                        subtitle: Text(
                          '${formatCurrency((item['price'] as num?) ?? 0)}'
                          ' × ${item['qty'] ?? 1}',
                        ),
                        trailing: Text(
                          formatCurrency(
                              (item['subtotal'] as num?) ?? 0),
                        ),
                      ),
                    const SizedBox(height: 8),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

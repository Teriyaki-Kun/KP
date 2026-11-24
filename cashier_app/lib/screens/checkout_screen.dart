import 'package:cashier_app/providers/cart_provider.dart';
import 'package:cashier_app/services/sale_service.dart';
import 'package:cashier_app/utils/currency_formatter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  String _paymentMethod = 'Cash';
  bool _isProcessing = false;

  static const _methods = ['Cash', 'Transfer', 'QRIS'];

  Future<void> _processPayment() async {
    final cart = ref.read(cartProvider);
    if (cart.isEmpty) return;

    setState(() => _isProcessing = true);
    try {
      await SaleService().recordSale(
        items: cart,
        paymentMethod: _paymentMethod,
      );
      ref.read(cartProvider.notifier).clear();

      if (mounted) {
        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            icon: const Icon(Icons.check_circle,
                color: Colors.green, size: 48),
            title: const Text('Pembayaran Berhasil!'),
            content: const Text('Transaksi telah tercatat.'),
            actions: [
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
        );
        if (mounted) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memproses: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final total = ref.watch(cartTotalProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Order summary ──
          Text('Ringkasan Pesanan', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                for (var i = 0; i < cart.length; i++) ...[
                  ListTile(
                    title: Text(cart[i].product.name),
                    subtitle: Text(
                      '${formatCurrency(cart[i].product.price)} × ${cart[i].quantity}',
                    ),
                    trailing: Text(
                      formatCurrency(cart[i].subtotal),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  if (i < cart.length - 1)
                    const Divider(height: 1, indent: 16),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── Total ──
          Card(
            color: theme.colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Total', style: theme.textTheme.titleMedium),
                  Text(
                    formatCurrency(total),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // ── Payment method ──
          Text('Metode Pembayaran', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            child: RadioGroup<String>(
              groupValue: _paymentMethod,
              onChanged: (v) {
                if (v != null) {
                  setState(() => _paymentMethod = v);
                }
              },
              child: Column(
                children: [
                  for (final method in _methods)
                    RadioListTile<String>(
                      title: Text(method),
                      value: method,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),

          // ── Pay button ──
          FilledButton.icon(
            onPressed: _isProcessing ? null : _processPayment,
            icon: _isProcessing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child:
                        CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.payment),
            label: Text(_isProcessing ? 'Memproses...' : 'Bayar'),
            style: FilledButton.styleFrom(
              minimumSize: const Size(double.infinity, 52),
            ),
          ),
        ],
      ),
    );
  }
}

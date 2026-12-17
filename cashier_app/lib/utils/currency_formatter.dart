import 'package:intl/intl.dart';
import '../models/sale.dart';
import '../models/store_settings.dart';

final _formatter = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp ',
  decimalDigits: 0,
);

/// Format angka sebagai Rupiah Indonesia (mis. Rp 25.000).
String formatCurrency(num value) => _formatter.format(value);

/// Format ringkas untuk label grafik agar tidak saling bertumpuk
/// (mis. Rp 1,5 jt atau Rp 250 rb).
String formatCompactCurrency(num value) {
  final abs = value.abs();
  final sign = value < 0 ? '-' : '';
  if (abs >= 1000000) {
    final jt = abs / 1000000;
    final text = jt == jt.roundToDouble()
        ? jt.toInt().toString()
        : jt.toStringAsFixed(1).replaceAll('.', ',');
    return '${sign}Rp $text jt';
  }
  if (abs >= 1000) {
    final rb = abs / 1000;
    final text = rb == rb.roundToDouble()
        ? rb.toInt().toString()
        : rb.toStringAsFixed(1).replaceAll('.', ',');
    return '${sign}Rp $text rb';
  }
  return formatCurrency(value);
}

/// Membuat teks struk digital siap salin atau bagikan (mis. ke WhatsApp).
String buildReceiptText({
  required Sale sale,
  required StoreSettings store,
}) {
  final dateStr = DateFormat('dd/MM/yyyy HH:mm').format(sale.createdAt);
  final buf = StringBuffer();

  buf.writeln(store.storeName.toUpperCase());
  if (store.address.isNotEmpty) buf.writeln(store.address);
  if (store.phone.isNotEmpty) buf.writeln('Telp: ${store.phone}');
  buf.writeln('================================');
  buf.writeln('No. Struk : ${sale.receiptNumber}');
  buf.writeln('Tanggal   : $dateStr');
  buf.writeln('Bayar     : ${sale.paymentMethod}');
  if (sale.isCancelled) {
    buf.writeln('STATUS    : DIBATALKAN');
  }
  buf.writeln('--------------------------------');

  for (final item in sale.items) {
    buf.writeln(item.productName);
    buf.writeln(
      '  ${item.quantity} ${item.unit} x ${formatCurrency(item.price)} = ${formatCurrency(item.subtotal)}',
    );
  }

  buf.writeln('--------------------------------');
  if (sale.discount > 0) {
    buf.writeln('Subtotal  : ${formatCurrency(sale.subtotal)}');
    buf.writeln('Diskon    : -${formatCurrency(sale.discount)}');
  }
  buf.writeln('TOTAL     : ${formatCurrency(sale.total)}');
  buf.writeln('Diterima  : ${formatCurrency(sale.paidAmount)}');
  buf.writeln('Kembali   : ${formatCurrency(sale.changeAmount)}');
  if (sale.note.isNotEmpty) {
    buf.writeln('Catatan   : ${sale.note}');
  }
  buf.writeln('================================');
  buf.writeln(store.receiptFooter);

  return buf.toString().trimRight();
}

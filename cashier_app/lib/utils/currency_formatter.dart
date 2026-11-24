import 'package:intl/intl.dart';

final _formatter = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp ',
  decimalDigits: 0,
);

/// Format a number as Indonesian Rupiah (e.g. Rp 25.000).
String formatCurrency(num value) => _formatter.format(value);

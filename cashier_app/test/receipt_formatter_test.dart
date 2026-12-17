import 'package:cashier_app/models/sale.dart';
import 'package:cashier_app/models/store_settings.dart';
import 'package:cashier_app/utils/currency_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Currency & Receipt formatter', () {
    test('formats Rupiah and compact Rupiah properly', () {
      expect(formatCurrency(25000), 'Rp 25.000');
      expect(formatCompactCurrency(500), 'Rp 500');
      expect(formatCompactCurrency(250000), 'Rp 250 rb');
      expect(formatCompactCurrency(1500000), 'Rp 1,5 jt');
    });

    test('builds readable Indonesian digital receipt text', () {
      final sale = Sale(
        id: 's1',
        receiptNumber: 'TRX-20261215-101500',
        items: const [
          SaleItem(
            productId: 'p1',
            productName: 'Buku Tulis Sidu 38 Lbr',
            unit: 'pcs',
            price: 4500,
            quantity: 4,
            subtotal: 18000,
          ),
        ],
        subtotal: 18000,
        discount: 2000,
        total: 16000,
        paidAmount: 20000,
        changeAmount: 4000,
        paymentMethod: 'Tunai',
        note: 'Bungkus plastik',
        createdAt: DateTime(2026, 12, 15, 10, 15),
      );

      const store = StoreSettings(
        storeName: 'ATK Jaya Makmur',
        address: 'Jl. Merdeka No. 10',
        phone: '08123456789',
        receiptFooter: 'Terima kasih, datang lagi ya!',
      );

      final text = buildReceiptText(sale: sale, store: store);

      expect(text, contains('ATK JAYA MAKMUR'));
      expect(text, contains('TRX-20261215-101500'));
      expect(text, contains('Buku Tulis Sidu 38 Lbr'));
      expect(text, contains('4 pcs x Rp 4.500 = Rp 18.000'));
      expect(text, contains('Diskon    : -Rp 2.000'));
      expect(text, contains('TOTAL     : Rp 16.000'));
      expect(text, contains('Kembali   : Rp 4.000'));
      expect(text, contains('Bungkus plastik'));
      expect(text, contains('Terima kasih, datang lagi ya!'));
    });
  });
}

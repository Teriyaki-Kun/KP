import 'package:cashier_app/models/product.dart';
import 'package:cashier_app/models/sale.dart';
import 'package:cashier_app/models/store_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Product model', () {
    test('parses new ATK schema and stock status getters accurately', () {
      final product = Product.fromMap('p1', {
        'name': 'Kertas HVS A4 70gr',
        'sku': 'ATK-005',
        'category': 'Kertas & Buku',
        'unit': 'rim',
        'price': 52000,
        'stock': 3,
        'minStock': 5,
        'isActive': true,
      });

      expect(product.id, 'p1');
      expect(product.name, 'Kertas HVS A4 70gr');
      expect(product.sku, 'ATK-005');
      expect(product.unit, 'rim');
      expect(product.price, 52000);
      expect(product.stock, 3);
      expect(product.isOutOfStock, false);
      expect(product.isLowStock, true);
      expect(product.needsRestock, true);
      expect(product.isActive, true);
    });

    test('supports legacy Indonesian/English fallback fields safely', () {
      final legacy = Product.fromMap('old1', {
        'nama': 'Pulpen Lama',
        'harga': 2500,
        'stok': 0,
        'satuan': 'buah',
        'isAvailable': false,
      });

      expect(legacy.name, 'Pulpen Lama');
      expect(legacy.price, 2500);
      expect(legacy.stock, 0);
      expect(legacy.unit, 'buah');
      expect(legacy.isActive, false);
      expect(legacy.isOutOfStock, true);
      expect(legacy.isLowStock, false);
      expect(legacy.needsRestock, true);
    });

    test('serializes cleanly to Firestore map', () {
      const product = Product(
        id: 'p2',
        name: '  Stapler HD-10  ',
        sku: ' ATK-008 ',
        category: 'Perlengkapan Kantor',
        unit: 'pcs',
        price: 14000,
        stock: -3,
        minStock: 5,
        isActive: true,
        imageUrl: '   ',
      );

      final map = product.toFirestore(useServerTimestamp: false);
      expect(map['name'], 'Stapler HD-10');
      expect(map['sku'], 'ATK-008');
      expect(map['stock'], 0);
      expect(map['imageUrl'], isNull);
      expect(map['isActive'], true);
    });
  });

  group('Sale model', () {
    test('parses complete sale with discount and change', () {
      final now = DateTime(2026, 12, 15, 14, 30);
      final sale = Sale.fromMap('sale1', {
        'receiptNumber': 'TRX-20261215-143000',
        'items': [
          {
            'productId': 'p1',
            'name': 'Pulpen Standard AE7',
            'sku': 'ATK-001',
            'unit': 'pcs',
            'price': 3000,
            'qty': 5,
            'subtotal': 15000,
          },
        ],
        'subtotal': 15000,
        'discount': 1000,
        'total': 14000,
        'paidAmount': 20000,
        'changeAmount': 6000,
        'paymentMethod': 'Tunai',
        'note': 'Untuk kantor',
        'status': 'completed',
        'createdAt': now,
      });

      expect(sale.receiptNumber, 'TRX-20261215-143000');
      expect(sale.items.length, 1);
      expect(sale.totalQuantity, 5);
      expect(sale.total, 14000);
      expect(sale.changeAmount, 6000);
      expect(sale.isCancelled, false);
    });

    test('normalizes legacy Cash method and waktu field', () {
      final sale = Sale.fromMap('abcdef123', {
        'total': 25000,
        'metodeBayar': 'Cash',
        'waktu': DateTime(2026, 12, 10, 9, 0),
        'items': [],
      });

      expect(sale.paymentMethod, 'Tunai');
      expect(sale.receiptNumber, 'TRX-ABCDEF');
      expect(sale.subtotal, 25000);
      expect(sale.paidAmount, 25000);
      expect(sale.changeAmount, 0);
    });
  });

  group('StoreSettings model', () {
    test('uses sensible Indonesian defaults when empty', () {
      final settings = StoreSettings.fromMap(null);
      expect(settings.storeName, 'Toko ATK');
      expect(settings.receiptFooter, 'Terima kasih telah berbelanja');
    });
  });
}

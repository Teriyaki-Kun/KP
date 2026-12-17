import 'package:cashier_app/models/product.dart';
import 'package:cashier_app/providers/cart_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const pen = Product(
    id: 'p1',
    name: 'Pulpen AE7',
    category: 'Alat Tulis',
    unit: 'pcs',
    price: 3000,
    stock: 3,
  );

  const emptyPaper = Product(
    id: 'p2',
    name: 'Kertas HVS A4',
    category: 'Kertas & Buku',
    unit: 'rim',
    price: 52000,
    stock: 0,
  );

  group('CartNotifier', () {
    test('rejects out-of-stock product', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final status = container.read(cartProvider.notifier).addProduct(emptyPaper);

      expect(status, CartActionStatus.outOfStock);
      expect(container.read(cartProvider), isEmpty);
    });

    test('caps quantity at available stock', () {
      final notifier = CartNotifier();

      expect(notifier.addProduct(pen), CartActionStatus.ok);
      expect(notifier.addProduct(pen), CartActionStatus.ok);
      expect(notifier.addProduct(pen), CartActionStatus.ok);
      expect(notifier.addProduct(pen), CartActionStatus.maxStockReached);
      expect(notifier.quantityOf(pen.id), 3);
    });

    test('setQuantity clamps to stock and removes item when zero', () {
      final notifier = CartNotifier();
      notifier.addProduct(pen);

      final clampResult = notifier.setQuantity(pen.id, 10);
      expect(clampResult, CartActionStatus.maxStockReached);
      expect(notifier.quantityOf(pen.id), 3);

      final removeResult = notifier.setQuantity(pen.id, 0);
      expect(removeResult, CartActionStatus.ok);
      expect(notifier.quantityOf(pen.id), 0);
    });

    test('decrementQuantity removes item when reaching 0', () {
      final notifier = CartNotifier();
      notifier.addProduct(pen);
      notifier.addProduct(pen);

      notifier.decrementQuantity(pen.id);
      expect(notifier.quantityOf(pen.id), 1);

      notifier.decrementQuantity(pen.id);
      expect(notifier.quantityOf(pen.id), 0);
    });

    test('cartTotalProvider and cartItemCountProvider compute accurately', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      container.read(cartProvider.notifier).addProduct(pen);
      container.read(cartProvider.notifier).incrementQuantity(pen.id);

      expect(container.read(cartItemCountProvider), 2);
      expect(container.read(cartTotalProvider), 6000);
    });
  });
}

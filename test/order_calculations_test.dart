import 'package:flutter_test/flutter_test.dart';
import 'package:pizzeria_pos/features/orders/domain/order_models.dart';

void main() {
  group('Calculs commande', () {
    test('lineTotal = prix × quantité', () {
      const line = CartLine(
        productId: 1,
        productName: 'Margherita',
        size: 'moyenne',
        unitPrice: 12000,
        quantity: 2,
      );
      expect(line.lineTotal, 24000);
    });

    test('lineTotal inclut les suppléments sélectionnés', () {
      const line = CartLine(
        productId: 1,
        productName: 'Margherita',
        size: 'moyenne',
        unitPrice: 12000,
        extraPrice: 2000,
        quantity: 2,
      );
      expect(line.lineTotal, 28000);
      expect(line.toOrderItem().unitPrice, 14000);
    });

    test('reste à payer', () {
      const order = Order(
        orderNumber: 'CMD-1',
        consumptionMode: 'sur_place',
        status: 'en_attente',
        total: 30000,
        paidAmount: 10000,
        createdAt: '2026-01-01',
        updatedAt: '2026-01-01',
      );
      expect(order.remaining, 20000);
    });

    test('reste ne descend pas sous 0', () {
      const order = Order(
        orderNumber: 'CMD-2',
        consumptionMode: 'sur_place',
        status: 'terminee',
        total: 10000,
        paidAmount: 15000,
        createdAt: '2026-01-01',
        updatedAt: '2026-01-01',
      );
      expect(order.remaining, 0);
    });
  });
}

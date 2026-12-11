import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/status_chip.dart';
import '../../orders/domain/order_models.dart';
import '../../shell/app_providers.dart';

class KitchenPage extends StatelessWidget {
  const KitchenPage({super.key});

  static const kitchenStatuses = [
    OrderStatus.pending,
    OrderStatus.confirmed,
    OrderStatus.preparing,
    OrderStatus.ready,
  ];

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final orders = state.orders
        .where((o) => kitchenStatuses.contains(o.status))
        .toList();

    final columns = {
      OrderStatus.pending: orders
          .where(
            (o) =>
                o.status == OrderStatus.pending ||
                o.status == OrderStatus.confirmed,
          )
          .toList(),
      OrderStatus.preparing: orders
          .where((o) => o.status == OrderStatus.preparing)
          .toList(),
      OrderStatus.ready: orders
          .where((o) => o.status == OrderStatus.ready)
          .toList(),
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cuisine — KDS'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => state.refreshOrders(),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 900;
          if (!wide) {
            return ListView(
              padding: const EdgeInsets.all(12),
              children: [
                _section(
                  context,
                  'Nouvelles / Confirmées',
                  columns[OrderStatus.pending]!,
                  OrderStatus.preparing,
                ),
                _section(
                  context,
                  'En préparation',
                  columns[OrderStatus.preparing]!,
                  OrderStatus.ready,
                ),
                _section(
                  context,
                  'Prêtes',
                  columns[OrderStatus.ready]!,
                  OrderStatus.completed,
                ),
              ],
            );
          }
          return Row(
            children: [
              Expanded(
                child: _column(
                  context,
                  'Nouvelles',
                  columns[OrderStatus.pending]!,
                  OrderStatus.preparing,
                  AppColors.warning,
                ),
              ),
              Expanded(
                child: _column(
                  context,
                  'En préparation',
                  columns[OrderStatus.preparing]!,
                  OrderStatus.ready,
                  AppColors.secondary,
                ),
              ),
              Expanded(
                child: _column(
                  context,
                  'Prêtes',
                  columns[OrderStatus.ready]!,
                  OrderStatus.completed,
                  AppColors.success,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _section(
    BuildContext context,
    String title,
    List<Order> orders,
    String nextStatus,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ),
        ...orders.map((o) => _ticket(context, o, nextStatus)),
        if (orders.isEmpty)
          const Padding(
            padding: EdgeInsets.all(8),
            child: Text('Aucune commande'),
          ),
      ],
    );
  }

  Widget _column(
    BuildContext context,
    String title,
    List<Order> orders,
    String nextStatus,
    Color color,
  ) {
    return Container(
      margin: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(14),
              ),
            ),
            child: Text(
              '$title (${orders.length})',
              style: TextStyle(fontWeight: FontWeight.bold, color: color),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(8),
              children: [
                ...orders.map((o) => _ticket(context, o, nextStatus)),
                if (orders.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: Text('Vide')),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _ticket(BuildContext context, Order order, String nextStatus) {
    final state = context.read<AppState>();
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    order.orderNumber,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                StatusChip(status: order.status),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              AppDateUtils.formatTime(
                AppDateUtils.tryParse(order.createdAt) ?? DateTime.now(),
              ),
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const Divider(),
            ...order.items.map(
              (i) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(
                  '${i.quantity}× ${i.productName} (${ProductSize.label(i.size)})'
                  '${i.notes != null ? '\n   → ${i.notes}' : ''}',
                ),
              ),
            ),
            if (order.notes?.isNotEmpty == true)
              Text(
                'Note: ${order.notes}',
                style: const TextStyle(fontStyle: FontStyle.italic),
              ),
            const SizedBox(height: 8),
            if (order.status == OrderStatus.ready &&
                order.consumptionMode == ConsumptionMode.delivery)
              const Text('En attente d’affectation à un livreur')
            else
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () =>
                      state.changeOrderStatus(order.id!, nextStatus),
                  child: Text('→ ${OrderStatus.label(nextStatus)}'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

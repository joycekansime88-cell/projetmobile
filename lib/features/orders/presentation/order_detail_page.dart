import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/status_chip.dart';
import '../../auth/domain/auth_models.dart';
import '../../invoices/data/invoice_service.dart';
import '../../payments/domain/payment.dart';
import '../../shell/app_providers.dart';
import '../domain/order_models.dart';

class OrderDetailPage extends StatefulWidget {
  final int orderId;

  const OrderDetailPage({super.key, required this.orderId});

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  Order? _order;
  List<Payment> _payments = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final state = context.read<AppState>();
    final order = await state.ordersRepo.getById(widget.orderId);
    final payments = await state.paymentsFor(widget.orderId);
    setState(() {
      _order = order;
      _payments = payments;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final messenger = ScaffoldMessenger.of(context);
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final order = _order;
    if (order == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Commande')),
        body: const Center(child: Text('Commande introuvable')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(order.orderNumber),
        actions: [
          IconButton(
            tooltip: 'Facture PDF',
            icon: const Icon(Icons.picture_as_pdf),
            onPressed: () async {
              await InvoiceService().preview(
                order: order,
                settings: state.settings,
                payments: _payments,
              );
            },
          ),
          IconButton(
            tooltip: 'Partager',
            icon: const Icon(Icons.share),
            onPressed: () async {
              await InvoiceService().share(
                order: order,
                settings: state.settings,
                payments: _payments,
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              StatusChip(status: order.status),
              const Spacer(),
              Text(
                AppDateUtils.format(
                  AppDateUtils.tryParse(order.createdAt) ?? DateTime.now(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              title: Text(order.customerName ?? 'Client passage'),
              subtitle: Text(
                '${order.customerPhone ?? '—'}\n'
                '${ConsumptionMode.label(order.consumptionMode)}',
              ),
              isThreeLine: true,
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                const ListTile(
                  title: Text(
                    'Articles',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                ...order.items.map(
                  (i) => ListTile(
                    title: Text(i.productName),
                    subtitle: Text(
                      '${ProductSize.label(i.size)} × ${i.quantity}'
                      '${i.extras != null ? ' • ${i.extras}' : ''}'
                      '${i.notes != null ? '\n${i.notes}' : ''}',
                    ),
                    trailing: Text(
                      CurrencyUtils.format(
                        i.lineTotal,
                        currency: state.settings.currency,
                      ),
                    ),
                  ),
                ),
                const Divider(),
                _row('Sous-total', order.subtotal, state),
                if (order.discount > 0)
                  _row('Réduction', -order.discount, state),
                if (order.deliveryFee > 0)
                  _row('Livraison', order.deliveryFee, state),
                _row('Total', order.total, state, bold: true),
                _row('Payé', order.paidAmount, state),
                _row('Reste', order.remaining, state),
                const SizedBox(height: 8),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (TenantContext.currentUser?.userRole == UserRole.restaurant) ...[
            Text(
              'Actions de la commande',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _availableTransitions(order).map((status) {
                final refuse = status == OrderStatus.cancelled;
                return FilledButton.tonal(
                  onPressed: () async {
                    try {
                      await state.changeOrderStatus(order.id!, status);
                      await _load();
                    } catch (error) {
                      if (mounted) {
                        messenger.showSnackBar(
                          SnackBar(content: Text('$error')),
                        );
                      }
                    }
                  },
                  child: Text(
                    refuse
                        ? 'Refuser / annuler'
                        : status == OrderStatus.confirmed
                        ? 'Accepter'
                        : status == OrderStatus.preparing
                        ? 'Démarrer la préparation'
                        : status == OrderStatus.ready
                        ? 'Marquer prête'
                        : 'Terminer',
                  ),
                );
              }).toList(),
            ),
            if (order.status == OrderStatus.ready &&
                order.consumptionMode == ConsumptionMode.delivery)
              const Text('Affectez un livreur depuis l’écran Livreurs.'),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Text('Paiements', style: Theme.of(context).textTheme.titleMedium),
              const Spacer(),
              FilledButton.icon(
                onPressed: order.remaining <= 0
                    ? null
                    : () => _addPayment(context, order),
                icon: const Icon(Icons.payment),
                label: const Text('Encaisser'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_payments.isEmpty)
            const Card(
              child: ListTile(title: Text('Aucun paiement enregistré')),
            )
          else
            ..._payments.map(
              (p) => Card(
                child: ListTile(
                  title: Text(
                    CurrencyUtils.format(
                      p.amount,
                      currency: state.settings.currency,
                    ),
                  ),
                  subtitle: Text(
                    '${PaymentMethod.label(p.method)} • ${PaymentStatus.label(p.status)}\n'
                    '${AppDateUtils.format(AppDateUtils.tryParse(p.createdAt) ?? DateTime.now())}',
                  ),
                  isThreeLine: true,
                ),
              ),
            ),
          if (order.notes?.isNotEmpty == true) ...[
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                title: const Text('Notes'),
                subtitle: Text(order.notes!),
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<String> _availableTransitions(Order order) {
    switch (order.status) {
      case OrderStatus.pending:
        return [OrderStatus.confirmed, OrderStatus.cancelled];
      case OrderStatus.confirmed:
        return [OrderStatus.preparing, OrderStatus.cancelled];
      case OrderStatus.preparing:
        return [OrderStatus.ready, OrderStatus.cancelled];
      case OrderStatus.ready:
        return order.consumptionMode == ConsumptionMode.delivery
            ? []
            : [OrderStatus.completed];
      default:
        return [];
    }
  }

  Widget _row(String label, int amount, AppState state, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(fontWeight: bold ? FontWeight.bold : null),
          ),
          const Spacer(),
          Text(
            CurrencyUtils.format(amount, currency: state.settings.currency),
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : null,
              color: bold ? AppColors.primary : null,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addPayment(BuildContext context, Order order) async {
    final amountCtrl = TextEditingController(text: '${order.remaining}');
    var method = PaymentMethod.cash;
    final notesCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setLocal) {
            return AlertDialog(
              title: const Text('Enregistrer un paiement'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Montant (FC)',
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: method,
                    decoration: const InputDecoration(labelText: 'Mode'),
                    items: const [
                      DropdownMenuItem(
                        value: PaymentMethod.cash,
                        child: Text('Espèces'),
                      ),
                      DropdownMenuItem(
                        value: PaymentMethod.mobileMoney,
                        child: Text('Mobile Money'),
                      ),
                      DropdownMenuItem(
                        value: PaymentMethod.card,
                        child: Text('Carte'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setLocal(() => method = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: notesCtrl,
                    decoration: const InputDecoration(labelText: 'Notes'),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Annuler'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Valider'),
                ),
              ],
            );
          },
        );
      },
    );

    if (ok == true && context.mounted) {
      try {
        await context.read<AppState>().addPayment(
          orderId: order.id!,
          amount: CurrencyUtils.parse(amountCtrl.text),
          method: method,
          notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
        );
        await _load();
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$e'), backgroundColor: AppColors.danger),
          );
        }
      }
    }
  }
}

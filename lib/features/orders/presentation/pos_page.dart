import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../core/widgets/product_image.dart';
import '../../products/domain/product_models.dart';
import '../../shell/app_providers.dart';
import '../domain/order_models.dart';

class PosPage extends StatefulWidget {
  const PosPage({super.key});

  @override
  State<PosPage> createState() => _PosPageState();
}

class _PosPageState extends State<PosPage> {
  String _query = '';
  int? _categoryId;
  bool _submitting = false;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final products = state.catalog.where((p) {
      if (!p.isAvailable) return false;
      if (_categoryId != null && p.categoryId != _categoryId) return false;
      if (_query.isNotEmpty) {
        return p.name.toLowerCase().contains(_query.toLowerCase());
      }
      return true;
    }).toList();

    final wide = MediaQuery.sizeOf(context).width >= 1000;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Caisse POS'),
        actions: [
          if (!wide)
            IconButton(
              icon: Badge(
                isLabelVisible: state.cart.isNotEmpty,
                label: Text('${state.cart.length}'),
                child: const Icon(Icons.shopping_cart_outlined),
              ),
              onPressed: () => _openCartSheet(context),
            ),
        ],
      ),
      body: Row(
        children: [
          Expanded(
            flex: 3,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      TextField(
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.search),
                          hintText: 'Rechercher une pizza...',
                        ),
                        onChanged: (v) => setState(() => _query = v),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 40,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: const Text('Toutes'),
                                selected: _categoryId == null,
                                onSelected: (_) =>
                                    setState(() => _categoryId = null),
                              ),
                            ),
                            ...state.categories.map(
                              (c) => Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text(c.name),
                                  selected: _categoryId == c.id,
                                  onSelected: (_) =>
                                      setState(() => _categoryId = c.id!),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: wide
                          ? 3
                          : (MediaQuery.sizeOf(context).width > 600 ? 2 : 1),
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.35,
                    ),
                    itemCount: products.length,
                    itemBuilder: (_, i) => _ProductCard(
                      product: products[i],
                      currency: state.settings.currency,
                      onTap: () => _pickProduct(context, products[i]),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (wide)
            SizedBox(
              width: 380,
              child: _CartPanel(
                submitting: _submitting,
                onSubmit: () => _submit(context),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _pickProduct(BuildContext context, Product product) async {
    if (product.sizes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aucune taille définie pour ce produit')),
      );
      return;
    }

    var selectedSize = product.sizes.first;
    var qty = 1;
    final extrasCtrl = TextEditingController();
    final notesCtrl = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setLocal) {
            return AlertDialog(
              title: Text(product.name),
              content: SizedBox(
                width: 360,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<ProductSizePrice>(
                      initialValue: selectedSize,
                      decoration: const InputDecoration(labelText: 'Taille'),
                      items: product.sizes
                          .map(
                            (s) => DropdownMenuItem(
                              value: s,
                              child: Text(
                                '${ProductSize.label(s.size)} — ${CurrencyUtils.format(s.price)}',
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setLocal(() => selectedSize = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Text('Quantité'),
                        const Spacer(),
                        IconButton(
                          onPressed: qty > 1
                              ? () => setLocal(() => qty--)
                              : null,
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        Text('$qty', style: const TextStyle(fontSize: 18)),
                        IconButton(
                          onPressed: () => setLocal(() => qty++),
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                      ],
                    ),
                    TextField(
                      controller: extrasCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Suppléments',
                        hintText: 'Ex: extra fromage',
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: notesCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Instructions',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Annuler'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Ajouter'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed == true && context.mounted) {
      context.read<AppState>().addToCart(
        CartLine(
          productId: product.id!,
          productName: product.name,
          size: selectedSize.size,
          unitPrice: selectedSize.price,
          quantity: qty,
          extras: extrasCtrl.text.trim().isEmpty
              ? null
              : extrasCtrl.text.trim(),
          notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
        ),
      );
    }
  }

  void _openCartSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.85,
        child: _CartPanel(
          submitting: _submitting,
          onSubmit: () async {
            Navigator.pop(context);
            await _submit(context);
          },
        ),
      ),
    );
  }

  Future<void> _submit(BuildContext context) async {
    final state = context.read<AppState>();
    if (state.cart.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Le panier est vide')));
      return;
    }
    setState(() => _submitting = true);
    try {
      final order = await state.submitOrder();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Commande ${order.orderNumber} enregistrée')),
      );
      context.push('/orders/${order.id}');
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur: $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
}

class _ProductCard extends StatelessWidget {
  final Product product;
  final String currency;
  final VoidCallback onTap;

  const _ProductCard({
    required this.product,
    required this.currency,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ProductImage(path: product.imagePath, size: 72),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      product.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      product.description ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'dès ${CurrencyUtils.format(product.minPrice, currency: currency)}',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.add_circle, color: AppColors.primary),
            ],
          ),
        ),
      ),
    );
  }
}

class _CartPanel extends StatelessWidget {
  final bool submitting;
  final Future<void> Function() onSubmit;

  const _CartPanel({required this.submitting, required this.onSubmit});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Material(
      color: Colors.white,
      elevation: 4,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: AppColors.primary,
            child: const Text(
              'Panier',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Expanded(
            child: state.cart.isEmpty
                ? const Center(child: Text('Ajoutez des pizzas'))
                : ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: state.cart.length,
                    separatorBuilder: (_, _) => const Divider(),
                    itemBuilder: (_, i) {
                      final line = state.cart[i];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(line.productName),
                        subtitle: Text(
                          '${ProductSize.label(line.size)} × ${line.quantity}'
                          '${line.extras != null ? '\n${line.extras}' : ''}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              CurrencyUtils.format(
                                line.lineTotal,
                                currency: state.settings.currency,
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => state.removeFromCart(i),
                            ),
                          ],
                        ),
                        onTap: () => state.updateCartQty(i, line.quantity + 1),
                        onLongPress: () =>
                            state.updateCartQty(i, line.quantity - 1),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                DropdownButtonFormField<String>(
                  initialValue: state.consumptionMode,
                  decoration: const InputDecoration(labelText: 'Mode'),
                  items: const [
                    DropdownMenuItem(
                      value: ConsumptionMode.dineIn,
                      child: Text('Sur place'),
                    ),
                    DropdownMenuItem(
                      value: ConsumptionMode.takeaway,
                      child: Text('À emporter'),
                    ),
                    DropdownMenuItem(
                      value: ConsumptionMode.delivery,
                      child: Text('Livraison'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) state.setConsumptionMode(v);
                  },
                ),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(state.selectedCustomer?.name ?? 'Client passage'),
                  subtitle: Text(
                    state.selectedCustomer?.phone ?? 'Sans compte client',
                  ),
                  trailing: const Icon(Icons.person_search),
                  onTap: () => _pickCustomer(context),
                ),
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Réduction (FC)',
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (v) {
                    state.setDiscount(CurrencyUtils.parse(v));
                  },
                ),
                const SizedBox(height: 8),
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Notes commande',
                  ),
                  onChanged: (v) => state.orderNotes = v,
                ),
                const SizedBox(height: 12),
                _totalRow('Sous-total', state.cartSubtotal, state),
                if (state.discount > 0)
                  _totalRow('Réduction', -state.discount, state),
                if (state.cartDeliveryFee > 0)
                  _totalRow('Livraison', state.cartDeliveryFee, state),
                _totalRow('Total', state.cartTotal, state, bold: true),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: submitting ? null : onSubmit,
                    icon: submitting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check),
                    label: Text(
                      submitting ? 'Enregistrement...' : 'Valider la commande',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _totalRow(
    String label,
    int amount,
    AppState state, {
    bool bold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          const Spacer(),
          Text(
            CurrencyUtils.format(amount, currency: state.settings.currency),
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              color: bold ? AppColors.primary : null,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickCustomer(BuildContext context) async {
    final state = context.read<AppState>();
    final selected = await showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Sélectionner un client'),
          content: SizedBox(
            width: 400,
            height: 400,
            child: ListView(
              children: [
                ListTile(
                  leading: const Icon(Icons.person_off_outlined),
                  title: const Text('Client passage'),
                  onTap: () => Navigator.pop(ctx, null),
                ),
                ...state.customers.map(
                  (c) => ListTile(
                    leading: const Icon(Icons.person_outline),
                    title: Text(c.name),
                    subtitle: Text(c.phone ?? ''),
                    onTap: () => Navigator.pop(ctx, c),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Fermer'),
            ),
          ],
        );
      },
    );
    state.setSelectedCustomer(selected);
  }
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/status_chip.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/domain/auth_models.dart';
import '../../orders/domain/order_models.dart';
import '../../shell/app_providers.dart';

class ClientPage extends StatefulWidget {
  const ClientPage({super.key});

  @override
  State<ClientPage> createState() => _ClientPageState();
}

class _ClientPageState extends State<ClientPage> {
  List<Map<String, Object?>> _restaurants = [];
  int? _restaurantId;
  List<Map<String, Object?>> _products = [];
  final List<CartLine> _cart = [];
  bool _loading = true;
  bool _placingOrder = false;
  int _restaurantDeliveryFee = AppConstants.defaultDeliveryFee;
  String _consumptionMode = ConsumptionMode.delivery;

  @override
  void initState() {
    super.initState();
    _loadRestaurants();
  }

  Future<void> _loadRestaurants() async {
    final db = await DatabaseHelper.instance.database;
    final restaurants = await db.query('restaurants', orderBy: 'name');
    if (!mounted) return;
    setState(() {
      _restaurants = restaurants;
      _restaurantId = restaurants.isEmpty
          ? null
          : restaurants.first['id'] as int;
    });
    await _loadMenu();
  }

  Future<void> _loadMenu() async {
    final restaurantId = _restaurantId;
    if (restaurantId == null) {
      setState(() {
        _products = [];
        _restaurantDeliveryFee = AppConstants.defaultDeliveryFee;
        _loading = false;
      });
      return;
    }
    setState(() => _loading = true);
    final db = await DatabaseHelper.instance.database;
    final feeRows = await db.query(
      'settings',
      columns: ['value'],
      where: 'restaurant_id = ? AND key = ?',
      whereArgs: [restaurantId, 'delivery_fee'],
      limit: 1,
    );
    final storedFee = feeRows.isEmpty
        ? null
        : feeRows.first['value'] as String?;
    final deliveryFee =
        int.tryParse(storedFee ?? '') ?? AppConstants.defaultDeliveryFee;
    final rows = await db.rawQuery(
      '''
      SELECT p.*, c.name AS category_name,
             MIN(ps.price) AS min_price
      FROM products p
      LEFT JOIN categories c ON c.id = p.category_id
      LEFT JOIN product_sizes ps ON ps.product_id = p.id
      WHERE p.restaurant_id = ? AND p.is_available = 1
      GROUP BY p.id
      ORDER BY c.name, p.name
    ''',
      [restaurantId],
    );
    final products = <Map<String, Object?>>[];
    for (final row in rows) {
      final extras = await db.rawQuery(
        '''
        SELECT e.id, e.name, e.price
        FROM extras e
        JOIN product_extras pe ON pe.extra_id = e.id
        WHERE pe.product_id = ? AND e.restaurant_id = ?
          AND e.is_available = 1
        ORDER BY e.name
      ''',
        [row['id'], restaurantId],
      );
      products.add({...row, 'extras': extras});
    }
    if (mounted) {
      setState(() {
        _products = products;
        _restaurantDeliveryFee = deliveryFee;
        _loading = false;
      });
    }
  }

  Future<void> _selectProduct(Map<String, Object?> product) async {
    final db = await DatabaseHelper.instance.database;
    final sizes = await db.query(
      'product_sizes',
      where: 'product_id = ?',
      whereArgs: [product['id']],
      orderBy:
          "CASE size WHEN 'petite' THEN 1 WHEN 'moyenne' THEN 2 ELSE 3 END",
    );
    if (sizes.isEmpty || !mounted) return;
    final extras =
        (product['extras'] as List?)?.cast<Map<String, Object?>>() ??
        <Map<String, Object?>>[];
    var selectedSize = sizes.first;
    final selectedExtraIds = <int>{};
    final selected = await showModalBottomSheet<Map<String, Object?>>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                product['name'] as String,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              ...sizes.map(
                (size) => ListTile(
                  selected: size['size'] == selectedSize['size'],
                  title: Text(ProductSize.label(size['size'] as String)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        CurrencyUtils.format((size['price'] as num).toInt()),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        size['size'] == selectedSize['size']
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                      ),
                    ],
                  ),
                  onTap: () => setSheetState(() => selectedSize = size),
                ),
              ),
              if (extras.isNotEmpty) ...[
                const Divider(),
                Text(
                  'Suppléments',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                ...extras.map(
                  (extra) => CheckboxListTile(
                    value: selectedExtraIds.contains(extra['id']),
                    title: Text(extra['name'] as String),
                    secondary: Text(
                      CurrencyUtils.format((extra['price'] as num).toInt()),
                    ),
                    onChanged: (checked) => setSheetState(() {
                      if (checked == true) {
                        selectedExtraIds.add(extra['id'] as int);
                      } else {
                        selectedExtraIds.remove(extra['id']);
                      }
                    }),
                  ),
                ),
              ],
              FilledButton(
                onPressed: () => Navigator.pop(context, {
                  'size': selectedSize,
                  'extras': extras
                      .where((extra) => selectedExtraIds.contains(extra['id']))
                      .toList(),
                }),
                child: const Text('Ajouter au panier'),
              ),
            ],
          ),
        ),
      ),
    );
    if (selected == null || !mounted) return;
    final selectedExtras = (selected['extras'] as List)
        .cast<Map<String, Object?>>();
    final size = selected['size'] as Map<String, Object?>;
    final extrasText = selectedExtras
        .map((extra) => extra['name'] as String)
        .join(', ');
    setState(() {
      _cart.add(
        CartLine(
          productId: product['id'] as int,
          productName: product['name'] as String,
          size: size['size'] as String,
          unitPrice: (size['price'] as num).toInt(),
          quantity: 1,
          extras: extrasText.isEmpty ? null : extrasText,
          extraPrice: selectedExtras.fold<int>(
            0,
            (total, extra) => total + (extra['price'] as num).toInt(),
          ),
          extraIds: selectedExtras.map((extra) => extra['id'] as int).toList(),
        ),
      );
    });
  }

  Future<void> _placeOrder() async {
    final restaurantId = _restaurantId;
    final user = TenantContext.currentUser;
    if (_cart.isEmpty || restaurantId == null || user == null) return;
    setState(() => _placingOrder = true);
    try {
      final state = context.read<AppState>();
      await state.ordersRepo.createOrder(
        restaurantId: restaurantId,
        lines: List<CartLine>.from(_cart),
        customerName: user.name,
        customerPhone: user.phone,
        consumptionMode: _consumptionMode,
        deliveryFee: _consumptionMode == ConsumptionMode.delivery
            ? _restaurantDeliveryFee
            : 0,
      );
      await state.refreshAll();
      if (!mounted) return;
      setState(_cart.clear);
      DefaultTabController.of(context).animateTo(1);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Commande envoyée au restaurant')),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _placingOrder = false);
    }
  }

  Future<void> _logout() async {
    await AuthRepository().logout();
    if (mounted) context.go('/auth');
  }

  @override
  Widget build(BuildContext context) {
    final user = TenantContext.currentUser;
    final state = context.watch<AppState>();
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Bonjour ${user?.name ?? ''}'),
          actions: [
            IconButton(
              tooltip: 'Déconnexion',
              onPressed: _logout,
              icon: const Icon(Icons.logout),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Menu'),
              Tab(text: 'Mes commandes'),
            ],
          ),
        ),
        body: TabBarView(
          children: [_buildMenu(state), _buildOrderHistory(state)],
        ),
      ),
    );
  }

  Widget _buildMenu(AppState state) => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.local_pizza_outlined,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Une envie de pizza ?',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Choisissez votre restaurant et régalez-vous.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        DropdownButtonFormField<int>(
          initialValue: _restaurantId,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.storefront_outlined),
            labelText: 'Choisir un restaurant',
            border: OutlineInputBorder(),
          ),
          items: _restaurants
              .map(
                (restaurant) => DropdownMenuItem(
                  value: restaurant['id'] as int,
                  child: Text(restaurant['name'] as String),
                ),
              )
              .toList(),
          onChanged: (id) {
            if (id == null || id == _restaurantId) return;
            setState(() {
              _restaurantId = id;
              _cart.clear();
            });
            _loadMenu();
          },
        ),
        const SizedBox(height: 12),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _products.isEmpty
              ? const Center(child: Text('Aucun produit disponible'))
              : ListView.builder(
                  itemCount: _products.length,
                  itemBuilder: (_, index) {
                    final product = _products[index];
                    return Card(
                      child: ListTile(
                        leading: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.secondary.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.local_pizza_outlined,
                            color: AppColors.primary,
                          ),
                        ),
                        title: Text(
                          product['name'] as String,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${product['category_name'] ?? ''}\n'
                          'À partir de ${CurrencyUtils.format((product['min_price'] as num?)?.toInt() ?? 0)}',
                        ),
                        isThreeLine: true,
                        trailing: IconButton(
                          tooltip: 'Choisir la taille',
                          icon: const Icon(Icons.add_circle),
                          onPressed: () => _selectProduct(product),
                        ),
                      ),
                    );
                  },
                ),
        ),
        if (_cart.isNotEmpty) ...[
          DropdownButtonFormField<String>(
            initialValue: _consumptionMode,
            decoration: const InputDecoration(labelText: 'Mode'),
            items: const [
              DropdownMenuItem(
                value: ConsumptionMode.delivery,
                child: Text('Livraison'),
              ),
              DropdownMenuItem(
                value: ConsumptionMode.takeaway,
                child: Text('À emporter'),
              ),
            ],
            onChanged: (mode) {
              if (mode != null) setState(() => _consumptionMode = mode);
            },
          ),
          const SizedBox(height: 8),
          ..._cart.map(
            (line) => ListTile(
              dense: true,
              title: Text(
                '${line.productName} — ${ProductSize.label(line.size)}',
              ),
              subtitle: Text(
                '${line.extras == null ? '' : '${line.extras} • '}'
                '${CurrencyUtils.format(line.unitPrice + line.extraPrice)}',
              ),
              trailing: IconButton(
                tooltip: 'Retirer du panier',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => setState(() => _cart.remove(line)),
              ),
            ),
          ),
          FilledButton.icon(
            onPressed: _placingOrder ? null : _placeOrder,
            icon: const Icon(Icons.shopping_cart_checkout),
            label: Text(
              _placingOrder
                  ? 'Envoi…'
                  : 'Commander (${_cart.length}) — ${CurrencyUtils.format(_cart.fold<int>(0, (total, line) => total + line.lineTotal) + (_consumptionMode == ConsumptionMode.delivery ? _restaurantDeliveryFee : 0))}',
            ),
          ),
        ],
      ],
    ),
  );

  Widget _buildOrderHistory(AppState state) {
    final orders = state.orders;
    return RefreshIndicator(
      onRefresh: state.refreshAll,
      child: orders.isEmpty
          ? ListView(
              children: const [
                SizedBox(height: 120),
                Center(child: Text('Vous n’avez pas encore de commande')),
              ],
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: orders.length,
              itemBuilder: (_, index) {
                final order = orders[index];
                return Card(
                  child: ListTile(
                    title: Text(order.orderNumber),
                    subtitle: Text(
                      '${AppDateUtils.format(AppDateUtils.tryParse(order.createdAt) ?? DateTime.now())}\n'
                      '${CurrencyUtils.format(order.total)}',
                    ),
                    isThreeLine: true,
                    trailing: StatusChip(status: order.status),
                  ),
                );
              },
            ),
    );
  }
}

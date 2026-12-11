import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/status_chip.dart';
import '../../auth/data/auth_repository.dart';
import '../../orders/data/delivery_repository.dart';
import '../../orders/data/order_repository.dart';

class CourierPage extends StatefulWidget {
  const CourierPage({super.key});

  @override
  State<CourierPage> createState() => _CourierPageState();
}

class _CourierPageState extends State<CourierPage> {
  final _deliveryRepository = DeliveryRepository();
  final _orderRepository = OrderRepository();
  List<Map<String, Object?>> _orders = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final orders = await _deliveryRepository.getCourierOrders();
    if (mounted) {
      setState(() {
        _orders = orders;
        _loading = false;
      });
    }
  }

  Future<void> _updateStatus(int id, String status) async {
    try {
      await _orderRepository.updateStatus(id, status);
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$error')));
      }
    }
  }

  Future<void> _logout() async {
    await AuthRepository().logout();
    if (mounted) context.go('/auth');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Mes livraisons'),
      actions: [
        IconButton(
          tooltip: 'Déconnexion',
          onPressed: _logout,
          icon: const Icon(Icons.logout),
        ),
      ],
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _orders.isEmpty
        ? const Center(child: Text('Aucune commande affectée'))
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _orders.length,
              itemBuilder: (_, index) {
                final order = _orders[index];
                final status = order['status'] as String;
                final id = order['id'] as int;
                return Card(
                  child: ListTile(
                    title: Text(
                      '${order['order_number']} — ${order['restaurant_name']}',
                    ),
                    subtitle: Text(
                      '${order['customer_name'] ?? 'Client'}\n'
                      '${order['customer_phone'] ?? ''}',
                    ),
                    isThreeLine: true,
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        StatusChip(status: status),
                        if (status == OrderStatus.ready)
                          TextButton(
                            onPressed: () =>
                                _updateStatus(id, OrderStatus.delivering),
                            child: const Text('Partir'),
                          )
                        else if (status == OrderStatus.delivering)
                          TextButton(
                            onPressed: () =>
                                _updateStatus(id, OrderStatus.completed),
                            child: const Text('Livrée'),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
  );
}

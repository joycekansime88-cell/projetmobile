import 'package:flutter/material.dart';

import '../../orders/data/delivery_repository.dart';

class CouriersPage extends StatefulWidget {
  const CouriersPage({super.key});

  @override
  State<CouriersPage> createState() => _CouriersPageState();
}

class _CouriersPageState extends State<CouriersPage> {
  final _repository = DeliveryRepository();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  List<Map<String, Object?>> _couriers = [];
  List<Map<String, Object?>> _orders = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final couriers = await _repository.getAvailableCouriers();
    final orders = await _repository.getUnassignedReadyOrders();
    if (mounted) {
      setState(() {
        _couriers = couriers;
        _orders = orders;
        _loading = false;
      });
    }
  }

  Future<void> _addCourier() async {
    try {
      await _repository.createCourier(
        name: _name.text,
        email: _email.text,
        phone: _phone.text,
        password: _password.text,
      );
      if (mounted) Navigator.pop(context);
      _name.clear();
      _email.clear();
      _phone.clear();
      _password.clear();
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$error')));
      }
    }
  }

  Future<void> _assign(int orderId, int courierId) async {
    try {
      await _repository.assignOrder(orderId: orderId, courierId: courierId);
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$error')));
      }
    }
  }

  Future<void> _showCreateCourier() async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nouveau livreur'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _field('Nom', _name),
              _field('E-mail', _email),
              _field('Téléphone', _phone),
              _field('Mot de passe', _password, secret: true),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: _addCourier,
            child: const Text('Créer le compte'),
          ),
        ],
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    bool secret = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: TextField(
      controller: controller,
      obscureText: secret,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Livreurs'),
      actions: [
        IconButton(
          tooltip: 'Actualiser',
          onPressed: _load,
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _showCreateCourier,
      icon: const Icon(Icons.person_add),
      label: const Text('Ajouter'),
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Livreurs disponibles',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                if (_couriers.isEmpty)
                  const ListTile(
                    title: Text('Aucun livreur disponible pour le moment'),
                  )
                else
                  ..._couriers.map(
                    (courier) => ListTile(
                      leading: const Icon(Icons.delivery_dining),
                      title: Text(courier['name'] as String),
                      subtitle: Text(
                        '${courier['email']} • ${courier['phone'] ?? ''}',
                      ),
                    ),
                  ),
                const Divider(height: 32),
                Text(
                  'Commandes de livraison prêtes',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                if (_orders.isEmpty)
                  const ListTile(title: Text('Aucune commande à affecter'))
                else
                  ..._orders.map(
                    (order) => Card(
                      child: ListTile(
                        title: Text(order['order_number'] as String),
                        subtitle: Text(
                          order['customer_name'] as String? ?? 'Client',
                        ),
                        trailing: DropdownButton<int>(
                          hint: const Text('Affecter'),
                          value: null,
                          items: _couriers
                              .map(
                                (courier) => DropdownMenuItem(
                                  value: courier['id'] as int,
                                  child: Text(courier['name'] as String),
                                ),
                              )
                              .toList(),
                          onChanged: _couriers.isEmpty
                              ? null
                              : (courierId) {
                                  if (courierId != null) {
                                    _assign(order['id'] as int, courierId);
                                  }
                                },
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
  );
}

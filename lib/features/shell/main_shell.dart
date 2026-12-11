import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../auth/data/auth_repository.dart';

class MainShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const MainShell({super.key, required this.navigationShell});

  static const _destinations = [
    _NavItem('/dashboard', 'Dashboard', Icons.dashboard_outlined),
    _NavItem('/pos', 'Caisse', Icons.point_of_sale_outlined),
    _NavItem('/orders', 'Commandes', Icons.receipt_long_outlined),
    _NavItem('/kitchen', 'Cuisine', Icons.soup_kitchen_outlined),
    _NavItem('/products', 'Produits', Icons.local_pizza_outlined),
    _NavItem('/customers', 'Clients', Icons.people_outline),
    _NavItem('/inventory', 'Stocks', Icons.inventory_2_outlined),
    _NavItem('/reports', 'Rapports', Icons.bar_chart_outlined),
    _NavItem('/couriers', 'Livreurs', Icons.delivery_dining_outlined),
    _NavItem('/settings', 'Paramètres', Icons.settings_outlined),
  ];

  void _goBranch(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  Future<void> _logout(BuildContext context) async {
    await AuthRepository().logout();
    if (context.mounted) context.go('/auth');
  }

  void _showMore(BuildContext context) {
    final pageContext = context;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(bottom: 12),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Text(
                'Autres espaces',
                style: Theme.of(sheetContext).textTheme.titleLarge,
              ),
            ),
            ...List.generate(_destinations.length - 4, (index) {
              final destinationIndex = index + 4;
              final destination = _destinations[destinationIndex];
              return ListTile(
                leading: Icon(destination.icon),
                title: Text(destination.label),
                selected: navigationShell.currentIndex == destinationIndex,
                onTap: () {
                  Navigator.pop(sheetContext);
                  _goBranch(destinationIndex);
                },
              );
            }),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Déconnexion'),
              onTap: () {
                Navigator.pop(sheetContext);
                _logout(pageContext);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final useRail = width >= 900;

    if (useRail) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: _goBranch,
              extended: width >= 1100,
              labelType: width >= 1100
                  ? NavigationRailLabelType.none
                  : NavigationRailLabelType.all,
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  children: [
                    const Icon(
                      Icons.local_pizza,
                      color: AppColors.primary,
                      size: 36,
                    ),
                    if (width >= 1100) ...[
                      const SizedBox(height: 8),
                      const Text(
                        'Pizzeria POS',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                    IconButton(
                      tooltip: 'Déconnexion',
                      onPressed: () => _logout(context),
                      icon: const Icon(Icons.logout),
                    ),
                  ],
                ),
              ),
              destinations: _destinations
                  .map(
                    (d) => NavigationRailDestination(
                      icon: Icon(d.icon),
                      label: Text(d.label),
                    ),
                  )
                  .toList(),
            ),
            const VerticalDivider(width: 1),
            Expanded(child: navigationShell),
          ],
        ),
      );
    }

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex < 4
            ? navigationShell.currentIndex
            : 4,
        onDestinationSelected: (index) {
          if (index == 4) {
            _showMore(context);
          } else {
            _goBranch(index);
          }
        },
        destinations: [
          ..._destinations
              .take(4)
              .map(
                (destination) => NavigationDestination(
                  icon: Icon(destination.icon),
                  label: destination.label,
                ),
              ),
          const NavigationDestination(
            icon: Icon(Icons.grid_view_rounded),
            label: 'Plus',
          ),
        ],
      ),
    );
  }
}

class _NavItem {
  final String path;
  final String label;
  final IconData icon;
  const _NavItem(this.path, this.label, this.icon);
}

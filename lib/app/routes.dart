import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/presentation/auth_page.dart';
import '../features/auth/domain/auth_models.dart';
import '../features/client/presentation/client_page.dart';
import '../features/courier/presentation/courier_page.dart';
import '../features/couriers/presentation/couriers_page.dart';
import '../features/customers/presentation/customers_page.dart';
import '../features/dashboard/presentation/dashboard_page.dart';
import '../features/inventory/presentation/inventory_page.dart';
import '../features/kitchen/presentation/kitchen_page.dart';
import '../features/orders/presentation/order_detail_page.dart';
import '../features/orders/presentation/orders_page.dart';
import '../features/orders/presentation/pos_page.dart';
import '../features/products/presentation/product_form_page.dart';
import '../features/products/presentation/products_page.dart';
import '../features/reports/presentation/reports_page.dart';
import '../features/settings/presentation/settings_page.dart';
import '../features/shell/main_shell.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

GoRouter createRouter() => GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: '/auth',
  redirect: (_, state) {
    final user = TenantContext.currentUser;
    final path = state.uri.path;
    if (user == null) return path == '/auth' ? null : '/auth';

    final home = switch (user.userRole) {
      UserRole.client => '/client',
      UserRole.livreur => '/courier',
      UserRole.restaurant => '/dashboard',
    };
    if (path == '/auth') return home;
    if (user.userRole == UserRole.client && path != '/client') return home;
    if (user.userRole == UserRole.livreur && path != '/courier') return home;
    if (user.userRole == UserRole.restaurant &&
        (path == '/client' || path == '/courier')) {
      return home;
    }
    return null;
  },
  routes: [
    GoRoute(path: '/auth', builder: (_, _) => const AuthPage()),
    GoRoute(path: '/client', builder: (_, _) => const ClientPage()),
    GoRoute(path: '/courier', builder: (_, _) => const CourierPage()),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          MainShell(navigationShell: navigationShell),
      branches: [
        _branch('/dashboard', const DashboardPage()),
        _branch('/pos', const PosPage()),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/orders',
              builder: (_, _) => const OrdersPage(),
              routes: [
                GoRoute(
                  path: ':id',
                  parentNavigatorKey: rootNavigatorKey,
                  builder: (_, state) => OrderDetailPage(
                    orderId: int.parse(state.pathParameters['id']!),
                  ),
                ),
              ],
            ),
          ],
        ),
        _branch('/kitchen', const KitchenPage()),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/products',
              builder: (_, _) => const ProductsPage(),
              routes: [
                GoRoute(
                  path: 'new',
                  parentNavigatorKey: rootNavigatorKey,
                  builder: (_, _) => const ProductFormPage(),
                ),
                GoRoute(
                  path: 'edit/:id',
                  parentNavigatorKey: rootNavigatorKey,
                  builder: (_, state) => ProductFormPage(
                    productId: int.parse(state.pathParameters['id']!),
                  ),
                ),
              ],
            ),
          ],
        ),
        _branch('/customers', const CustomersPage()),
        _branch('/inventory', const InventoryPage()),
        _branch('/reports', const ReportsPage()),
        _branch('/couriers', const CouriersPage()),
        _branch('/settings', const SettingsPage()),
      ],
    ),
  ],
);

StatefulShellBranch _branch(String path, Widget page) => StatefulShellBranch(
  routes: [GoRoute(path: path, builder: (_, _) => page)],
);

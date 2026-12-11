import '../../../core/constants/app_constants.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/utils/date_utils.dart';
import '../../auth/domain/auth_models.dart';
import '../domain/order_models.dart';

class DashboardStats {
  final int todayRevenue;
  final int totalOrders;
  final int pendingOrders;
  final int completedOrders;
  final int availableProducts;
  final int lowStockCount;
  final List<Order> recentOrders;
  final List<DailySale> dailySales;
  final List<DailySale> monthlySales;

  const DashboardStats({
    required this.todayRevenue,
    required this.totalOrders,
    required this.pendingOrders,
    required this.completedOrders,
    required this.availableProducts,
    required this.lowStockCount,
    required this.recentOrders,
    required this.dailySales,
    required this.monthlySales,
  });
}

class DailySale {
  final String label;
  final int amount;

  const DailySale(this.label, this.amount);
}

class ReportData {
  final int revenue;
  final int orderCount;
  final int paymentsReceived;
  final int paymentsPending;
  final List<ProductSale> topProducts;
  final List<ProductSale> bottomProducts;
  final List<DailySale> chart;

  const ReportData({
    required this.revenue,
    required this.orderCount,
    required this.paymentsReceived,
    required this.paymentsPending,
    required this.topProducts,
    required this.bottomProducts,
    required this.chart,
  });
}

class ProductSale {
  final String name;
  final int quantity;
  final int revenue;

  const ProductSale({
    required this.name,
    required this.quantity,
    required this.revenue,
  });
}

class OrderRepository {
  final DatabaseHelper _dbHelper;

  OrderRepository({DatabaseHelper? dbHelper})
    : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<String> _nextOrderNumber(dynamic txn) async {
    final today = AppDateUtils.toSqlDate(DateTime.now()).replaceAll('-', '');
    final rows = await txn.rawQuery(
      'SELECT COUNT(*) AS c FROM orders WHERE order_number LIKE ?',
      ['CMD-$today-%'],
    );
    final count = (rows.first['c'] as int? ?? 0) + 1;
    return 'CMD-$today-${count.toString().padLeft(4, '0')}';
  }

  Future<Order> createOrder({
    required int restaurantId,
    required List<CartLine> lines,
    int? customerId,
    String? customerName,
    String? customerPhone,
    required String consumptionMode,
    int discount = 0,
    int deliveryFee = 0,
    String? notes,
  }) async {
    if (lines.isEmpty) throw Exception('Le panier est vide');
    final user = TenantContext.currentUser;
    if (user == null ||
        (user.userRole != UserRole.client &&
            user.userRole != UserRole.restaurant)) {
      throw StateError('Connectez-vous pour passer une commande.');
    }
    if (user.userRole == UserRole.restaurant &&
        user.restaurantId != restaurantId) {
      throw StateError('Le restaurant ne peut commander que pour son compte.');
    }
    if (restaurantId <= 0 ||
        discount < 0 ||
        deliveryFee < 0 ||
        ![
          ConsumptionMode.dineIn,
          ConsumptionMode.takeaway,
          ConsumptionMode.delivery,
        ].contains(consumptionMode)) {
      throw ArgumentError('Les informations de commande sont invalides.');
    }
    if (user.userRole == UserRole.client && discount != 0) {
      throw StateError('Un client ne peut pas appliquer une réduction.');
    }
    final db = await _dbHelper.database;
    final now = AppDateUtils.toSql(DateTime.now());

    return db.transaction((txn) async {
      final validatedLines = <CartLine>[];
      for (final line in lines) {
        if (line.quantity <= 0) {
          throw ArgumentError('La quantité doit être supérieure à zéro.');
        }
        final products = await txn.rawQuery(
          '''
          SELECT p.id
          FROM products p
          JOIN product_sizes ps ON ps.product_id = p.id
          WHERE p.id = ? AND p.restaurant_id = ? AND p.is_available = 1
            AND ps.size = ? AND ps.price = ?
          LIMIT 1
        ''',
          [line.productId, restaurantId, line.size, line.unitPrice],
        );
        if (products.isEmpty) {
          throw StateError('Un produit du panier n’appartient plus à ce menu.');
        }

        final extraIds = line.extraIds.toSet().toList();
        final selectedExtras = <Map<String, Object?>>[];
        if (extraIds.isNotEmpty) {
          final placeholders = List.filled(extraIds.length, '?').join(', ');
          selectedExtras.addAll(
            await txn.rawQuery(
              '''
            SELECT e.id, e.name, e.price
            FROM extras e
            JOIN product_extras pe ON pe.extra_id = e.id
            WHERE pe.product_id = ? AND e.restaurant_id = ?
              AND e.is_available = 1 AND e.id IN ($placeholders)
          ''',
              [line.productId, restaurantId, ...extraIds],
            ),
          );
          if (selectedExtras.length != extraIds.length) {
            throw StateError(
              'Un supplément sélectionné n’est plus disponible pour ce produit.',
            );
          }
        } else if (user.userRole == UserRole.client &&
            (line.extras?.isNotEmpty == true || line.extraPrice != 0)) {
          throw StateError('Sélection de suppléments invalide.');
        }
        final extraPrice = selectedExtras.fold<int>(
          0,
          (total, extra) => total + (extra['price'] as num).toInt(),
        );
        validatedLines.add(
          line.copyWith(
            extras: selectedExtras.isEmpty
                ? (user.userRole == UserRole.client ? null : line.extras)
                : selectedExtras
                      .map((extra) => extra['name'] as String)
                      .join(', '),
            extraPrice: extraPrice,
            extraIds: extraIds,
          ),
        );
      }

      final subtotal = validatedLines.fold<int>(
        0,
        (sum, line) => sum + line.lineTotal,
      );
      final total = (subtotal - discount + deliveryFee).clamp(0, 1 << 31);

      // Déduction stock via recettes
      for (final line in validatedLines) {
        final recipes = await txn.rawQuery(
          '''
          SELECT r.ingredient_id, r.quantity_needed, i.name, i.quantity
          FROM recipes r
          JOIN ingredients i ON i.id = r.ingredient_id
          WHERE r.product_id = ? AND i.restaurant_id = ?
        ''',
          [line.productId, restaurantId],
        );

        for (final recipe in recipes) {
          final needed =
              (recipe['quantity_needed'] as num).toDouble() * line.quantity;
          final available = (recipe['quantity'] as num).toDouble();
          if (available < needed) {
            throw Exception(
              'Stock insuffisant: ${recipe['name']} '
              '(${available.toStringAsFixed(2)} < ${needed.toStringAsFixed(2)})',
            );
          }
        }
      }

      for (final line in validatedLines) {
        final recipes = await txn.rawQuery(
          '''
          SELECT r.ingredient_id, r.quantity_needed
          FROM recipes r
          JOIN ingredients i ON i.id = r.ingredient_id
          WHERE r.product_id = ? AND i.restaurant_id = ?
        ''',
          [line.productId, restaurantId],
        );

        for (final recipe in recipes) {
          final ingredientId = recipe['ingredient_id'] as int;
          final needed =
              (recipe['quantity_needed'] as num).toDouble() * line.quantity;
          await txn.rawUpdate(
            'UPDATE ingredients SET quantity = quantity - ? WHERE id = ? AND restaurant_id = ?',
            [needed, ingredientId, restaurantId],
          );
          await txn.insert('stock_movements', {
            'ingredient_id': ingredientId,
            'type': 'sortie',
            'quantity': needed,
            'reason': 'Vente ${line.productName}',
            'order_id': null,
            'created_at': now,
          });
        }
      }

      final orderNumber = await _nextOrderNumber(txn);
      final orderId = await txn.insert('orders', {
        'restaurant_id': restaurantId,
        'customer_user_id': user.userRole == UserRole.client ? user.id : null,
        'order_number': orderNumber,
        'customer_id': customerId,
        'customer_name': customerName,
        'customer_phone': customerPhone,
        'consumption_mode': consumptionMode,
        'status': OrderStatus.pending,
        'subtotal': subtotal,
        'discount': discount,
        'delivery_fee': deliveryFee,
        'total': total,
        'paid_amount': 0,
        'notes': notes,
        'created_at': now,
        'updated_at': now,
      });

      // Lier mouvements au order_id
      await txn.rawUpdate(
        "UPDATE stock_movements SET order_id = ? WHERE order_id IS NULL AND created_at = ? AND reason LIKE 'Vente %'",
        [orderId, now],
      );

      final items = <OrderItem>[];
      for (final line in validatedLines) {
        final item = line.toOrderItem();
        final itemId = await txn.insert('order_items', {
          ...item.toMap(),
          'order_id': orderId,
        });
        items.add(
          OrderItem(
            id: itemId,
            orderId: orderId,
            productId: item.productId,
            productName: item.productName,
            size: item.size,
            unitPrice: item.unitPrice,
            quantity: item.quantity,
            extras: item.extras,
            notes: item.notes,
            lineTotal: item.lineTotal,
          ),
        );
      }

      return Order(
        id: orderId,
        orderNumber: orderNumber,
        customerId: customerId,
        customerName: customerName,
        customerPhone: customerPhone,
        consumptionMode: consumptionMode,
        status: OrderStatus.pending,
        subtotal: subtotal,
        discount: discount,
        deliveryFee: deliveryFee,
        total: total,
        paidAmount: 0,
        notes: notes,
        createdAt: now,
        updatedAt: now,
        items: items,
      );
    });
  }

  Future<List<Order>> getOrders({
    String? status,
    DateTime? from,
    DateTime? to,
    String? query,
  }) async {
    final user = TenantContext.currentUser;
    if (user == null) return [];
    final db = await _dbHelper.database;
    final where = <String>[];
    final args = <Object?>[];

    if (user.userRole == UserRole.restaurant) {
      where.add('restaurant_id = ?');
      args.add(TenantContext.requireRestaurantId());
    } else if (user.userRole == UserRole.client) {
      where.add('customer_user_id = ?');
      args.add(user.id);
    } else {
      where.add('courier_id = ?');
      args.add(user.id);
      where.add('restaurant_id = ?');
      args.add(user.restaurantId);
    }
    if (status != null && status.isNotEmpty) {
      where.add('status = ?');
      args.add(status);
    }
    if (from != null) {
      where.add('created_at >= ?');
      args.add(AppDateUtils.toSql(from));
    }
    if (to != null) {
      where.add('created_at <= ?');
      args.add(AppDateUtils.toSql(to));
    }
    if (query != null && query.trim().isNotEmpty) {
      where.add(
        '(order_number LIKE ? OR customer_name LIKE ? OR customer_phone LIKE ?)',
      );
      final q = '%${query.trim()}%';
      args.addAll([q, q, q]);
    }

    final rows = await db.query(
      'orders',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'created_at DESC',
    );

    final orders = <Order>[];
    for (final row in rows) {
      final items = await getItems(row['id'] as int);
      orders.add(Order.fromMap(row, items: items));
    }
    return orders;
  }

  Future<List<OrderItem>> getItems(int orderId) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'order_items',
      where: 'order_id = ?',
      whereArgs: [orderId],
    );
    return rows.map(OrderItem.fromMap).toList();
  }

  Future<Order?> getById(int id) async {
    final user = TenantContext.currentUser;
    if (user == null) return null;
    final db = await _dbHelper.database;
    final where = user.userRole == UserRole.restaurant
        ? 'id = ? AND restaurant_id = ?'
        : user.userRole == UserRole.client
        ? 'id = ? AND customer_user_id = ?'
        : 'id = ? AND courier_id = ? AND restaurant_id = ?';
    final tenantArgs = user.userRole == UserRole.restaurant
        ? [id, TenantContext.requireRestaurantId()]
        : user.userRole == UserRole.client
        ? [id, user.id]
        : [id, user.id, user.restaurantId];
    final rows = await db.query('orders', where: where, whereArgs: tenantArgs);
    if (rows.isEmpty) return null;
    final items = await getItems(id);
    return Order.fromMap(rows.first, items: items);
  }

  Future<void> updateStatus(int orderId, String status) async {
    if (!OrderStatus.all.contains(status)) {
      throw ArgumentError.value(status, 'status', 'Statut inconnu.');
    }
    final user = TenantContext.currentUser;
    if (user == null) throw StateError('Aucun utilisateur connecté.');
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      final orderRows = await txn.query(
        'orders',
        where: user.userRole == UserRole.restaurant
            ? 'id = ? AND restaurant_id = ?'
            : user.userRole == UserRole.livreur
            ? 'id = ? AND courier_id = ? AND restaurant_id = ?'
            : 'id = ? AND customer_user_id = ?',
        whereArgs: user.userRole == UserRole.restaurant
            ? [orderId, TenantContext.requireRestaurantId()]
            : user.userRole == UserRole.livreur
            ? [orderId, user.id, user.restaurantId]
            : [orderId, user.id],
        limit: 1,
      );
      if (orderRows.isEmpty) throw StateError('Commande introuvable.');
      final order = orderRows.first;
      final current = order['status'] as String;

      final allowed = user.userRole == UserRole.restaurant
          ? switch (current) {
              OrderStatus.pending =>
                status == OrderStatus.confirmed ||
                    status == OrderStatus.cancelled ||
                    status == OrderStatus.preparing,
              OrderStatus.confirmed =>
                status == OrderStatus.preparing ||
                    status == OrderStatus.cancelled,
              OrderStatus.preparing =>
                status == OrderStatus.ready || status == OrderStatus.cancelled,
              OrderStatus.ready =>
                status == OrderStatus.completed &&
                    order['consumption_mode'] != ConsumptionMode.delivery,
              _ => false,
            }
          : user.userRole == UserRole.livreur
          ? (current == OrderStatus.ready &&
                    status == OrderStatus.delivering) ||
                (current == OrderStatus.delivering &&
                    status == OrderStatus.completed)
          : false;
      if (!allowed) {
        throw StateError('Ce changement de statut n’est pas autorisé.');
      }
      await txn.update(
        'orders',
        {'status': status, 'updated_at': AppDateUtils.toSql(DateTime.now())},
        where: 'id = ?',
        whereArgs: [orderId],
      );
      if (user.userRole == UserRole.livreur &&
          status == OrderStatus.completed) {
        await txn.update(
          'delivery_assignments',
          {'completed_at': AppDateUtils.toSql(DateTime.now())},
          where: 'order_id = ? AND courier_id = ? AND completed_at IS NULL',
          whereArgs: [orderId, user.id],
        );
      }
    });
  }

  Future<DashboardStats> getDashboardStats() async {
    if (TenantContext.currentUser?.userRole != UserRole.restaurant) {
      return const DashboardStats(
        todayRevenue: 0,
        totalOrders: 0,
        pendingOrders: 0,
        completedOrders: 0,
        availableProducts: 0,
        lowStockCount: 0,
        recentOrders: [],
        dailySales: [],
        monthlySales: [],
      );
    }
    final restaurantId = TenantContext.requireRestaurantId();
    final db = await _dbHelper.database;
    final now = DateTime.now();
    final start = AppDateUtils.toSql(AppDateUtils.startOfDay(now));
    final end = AppDateUtils.toSql(AppDateUtils.endOfDay(now));

    final revenueRows = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(total), 0) AS s FROM orders
      WHERE restaurant_id = ? AND created_at >= ? AND created_at <= ?
      AND status != ?
    ''',
      [restaurantId, start, end, OrderStatus.cancelled],
    );

    final totalOrdersRows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM orders WHERE restaurant_id = ? AND created_at >= ? AND created_at <= ?',
      [restaurantId, start, end],
    );

    final pendingRows = await db.rawQuery(
      '''
      SELECT COUNT(*) AS c FROM orders
      WHERE restaurant_id = ? AND status IN (?, ?, ?, ?)
    ''',
      [
        restaurantId,
        OrderStatus.pending,
        OrderStatus.confirmed,
        OrderStatus.preparing,
        OrderStatus.ready,
      ],
    );

    final completedRows = await db.rawQuery(
      '''
      SELECT COUNT(*) AS c FROM orders
      WHERE restaurant_id = ? AND status = ? AND created_at >= ? AND created_at <= ?
    ''',
      [restaurantId, OrderStatus.completed, start, end],
    );

    final availableRows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM products WHERE restaurant_id = ? AND is_available = 1',
      [restaurantId],
    );

    final lowStockRows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM ingredients WHERE restaurant_id = ? AND quantity <= alert_threshold',
      [restaurantId],
    );

    final recent = await getOrders();
    final dailySales = await _salesLastDays(7, restaurantId);
    final monthlySales = await _salesLastMonths(6, restaurantId);

    return DashboardStats(
      todayRevenue: revenueRows.first['s'] as int? ?? 0,
      totalOrders: totalOrdersRows.first['c'] as int? ?? 0,
      pendingOrders: pendingRows.first['c'] as int? ?? 0,
      completedOrders: completedRows.first['c'] as int? ?? 0,
      availableProducts: availableRows.first['c'] as int? ?? 0,
      lowStockCount: lowStockRows.first['c'] as int? ?? 0,
      recentOrders: recent.take(8).toList(),
      dailySales: dailySales,
      monthlySales: monthlySales,
    );
  }

  Future<List<DailySale>> _salesLastDays(int days, int restaurantId) async {
    final db = await _dbHelper.database;
    final result = <DailySale>[];
    final now = DateTime.now();
    for (var i = days - 1; i >= 0; i--) {
      final day = now.subtract(Duration(days: i));
      final start = AppDateUtils.toSql(AppDateUtils.startOfDay(day));
      final end = AppDateUtils.toSql(AppDateUtils.endOfDay(day));
      final rows = await db.rawQuery(
        '''
        SELECT COALESCE(SUM(total), 0) AS s FROM orders
        WHERE restaurant_id = ? AND created_at >= ? AND created_at <= ? AND status != ?
      ''',
        [restaurantId, start, end, OrderStatus.cancelled],
      );
      result.add(
        DailySale(
          AppDateUtils.displayDate.format(day).substring(0, 5),
          rows.first['s'] as int? ?? 0,
        ),
      );
    }
    return result;
  }

  Future<List<DailySale>> _salesLastMonths(int months, int restaurantId) async {
    final db = await _dbHelper.database;
    final result = <DailySale>[];
    final now = DateTime.now();
    for (var i = months - 1; i >= 0; i--) {
      final month = DateTime(now.year, now.month - i, 1);
      final next = DateTime(month.year, month.month + 1, 1);
      final rows = await db.rawQuery(
        '''
        SELECT COALESCE(SUM(total), 0) AS s FROM orders
        WHERE restaurant_id = ? AND created_at >= ? AND created_at < ? AND status != ?
      ''',
        [
          restaurantId,
          AppDateUtils.toSql(month),
          AppDateUtils.toSql(next),
          OrderStatus.cancelled,
        ],
      );
      result.add(
        DailySale(
          '${month.month.toString().padLeft(2, '0')}/${month.year}',
          rows.first['s'] as int? ?? 0,
        ),
      );
    }
    return result;
  }

  Future<ReportData> getReport({
    required DateTime from,
    required DateTime to,
  }) async {
    final restaurantId = TenantContext.requireRestaurantId();
    final db = await _dbHelper.database;
    final fromSql = AppDateUtils.toSql(from);
    final toSql = AppDateUtils.toSql(to);

    final revenueRows = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(total), 0) AS s, COUNT(*) AS c FROM orders
      WHERE restaurant_id = ? AND created_at >= ? AND created_at <= ? AND status != ?
    ''',
      [restaurantId, fromSql, toSql, OrderStatus.cancelled],
    );

    final paidRows = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(p.amount), 0) AS s
      FROM payments p JOIN orders o ON o.id = p.order_id
      WHERE o.restaurant_id = ? AND p.created_at >= ? AND p.created_at <= ?
    ''',
      [restaurantId, fromSql, toSql],
    );

    final pendingRows = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(total - paid_amount), 0) AS s FROM orders
      WHERE restaurant_id = ? AND created_at >= ? AND created_at <= ?
      AND status != ? AND paid_amount < total
    ''',
      [restaurantId, fromSql, toSql, OrderStatus.cancelled],
    );

    final productRows = await db.rawQuery(
      '''
      SELECT oi.product_name AS name,
             SUM(oi.quantity) AS qty,
             SUM(oi.line_total) AS revenue
      FROM order_items oi
      JOIN orders o ON o.id = oi.order_id
      WHERE o.restaurant_id = ? AND o.created_at >= ? AND o.created_at <= ? AND o.status != ?
      GROUP BY oi.product_name
      ORDER BY qty DESC
    ''',
      [restaurantId, fromSql, toSql, OrderStatus.cancelled],
    );

    final products = productRows
        .map(
          (r) => ProductSale(
            name: r['name'] as String,
            quantity: r['qty'] as int? ?? 0,
            revenue: r['revenue'] as int? ?? 0,
          ),
        )
        .toList();

    final chart = <DailySale>[];
    var cursor = AppDateUtils.startOfDay(from);
    final end = AppDateUtils.startOfDay(to);
    while (!cursor.isAfter(end)) {
      final s = AppDateUtils.toSql(AppDateUtils.startOfDay(cursor));
      final e = AppDateUtils.toSql(AppDateUtils.endOfDay(cursor));
      final rows = await db.rawQuery(
        '''
        SELECT COALESCE(SUM(total), 0) AS s FROM orders
        WHERE restaurant_id = ? AND created_at >= ? AND created_at <= ? AND status != ?
      ''',
        [restaurantId, s, e, OrderStatus.cancelled],
      );
      chart.add(
        DailySale(
          AppDateUtils.displayDate.format(cursor).substring(0, 5),
          rows.first['s'] as int? ?? 0,
        ),
      );
      cursor = cursor.add(const Duration(days: 1));
      if (chart.length > 31) break;
    }

    return ReportData(
      revenue: revenueRows.first['s'] as int? ?? 0,
      orderCount: revenueRows.first['c'] as int? ?? 0,
      paymentsReceived: paidRows.first['s'] as int? ?? 0,
      paymentsPending: pendingRows.first['s'] as int? ?? 0,
      topProducts: products.take(5).toList(),
      bottomProducts: products.reversed.take(5).toList(),
      chart: chart,
    );
  }
}

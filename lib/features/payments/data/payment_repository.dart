import '../../../core/constants/app_constants.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/utils/date_utils.dart';
import '../../auth/domain/auth_models.dart';
import '../domain/payment.dart';

class PaymentRepository {
  final DatabaseHelper _dbHelper;

  PaymentRepository({DatabaseHelper? dbHelper})
    : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<List<Payment>> getByOrder(int orderId) async {
    final restaurantId = _restaurantId;
    if (restaurantId == null) return [];
    final db = await _dbHelper.database;
    final rows = await db.rawQuery(
      '''
      SELECT p.*
      FROM payments p
      JOIN orders o ON o.id = p.order_id
      WHERE p.order_id = ? AND o.restaurant_id = ?
      ORDER BY p.created_at DESC
    ''',
      [orderId, restaurantId],
    );
    return rows.map(Payment.fromMap).toList();
  }

  Future<List<Payment>> getAll({DateTime? from, DateTime? to}) async {
    final restaurantId = _restaurantId;
    if (restaurantId == null) return [];
    final db = await _dbHelper.database;
    final where = <String>['o.restaurant_id = ?'];
    final args = <Object?>[restaurantId];
    if (from != null) {
      where.add('created_at >= ?');
      args.add(AppDateUtils.toSql(from));
    }
    if (to != null) {
      where.add('created_at <= ?');
      args.add(AppDateUtils.toSql(to));
    }
    final rows = await db.rawQuery('''
      SELECT p.*
      FROM payments p
      JOIN orders o ON o.id = p.order_id
      WHERE ${where.join(' AND ')}
      ORDER BY p.created_at DESC
    ''', args);
    return rows.map(Payment.fromMap).toList();
  }

  Future<int> addPayment({
    required int orderId,
    required int amount,
    required String method,
    String? notes,
  }) async {
    final restaurantId = TenantContext.requireRestaurantId();
    if (amount <= 0) throw Exception('Montant invalide');
    final db = await _dbHelper.database;
    final now = AppDateUtils.toSql(DateTime.now());

    return db.transaction((txn) async {
      final orderRows = await txn.query(
        'orders',
        where: 'id = ? AND restaurant_id = ?',
        whereArgs: [orderId, restaurantId],
      );
      if (orderRows.isEmpty) throw Exception('Commande introuvable');
      final order = orderRows.first;
      final total = order['total'] as int;
      final paid = order['paid_amount'] as int;
      final newPaid = paid + amount;
      final remaining = total - newPaid;

      final status = remaining <= 0
          ? PaymentStatus.paid
          : (newPaid > 0 ? PaymentStatus.partial : PaymentStatus.pending);

      final paymentId = await txn.insert('payments', {
        'order_id': orderId,
        'amount': amount,
        'method': method,
        'status': status,
        'notes': notes,
        'created_at': now,
      });

      await txn.update(
        'orders',
        {'paid_amount': newPaid > total ? total : newPaid, 'updated_at': now},
        where: 'id = ?',
        whereArgs: [orderId],
      );

      return paymentId;
    });
  }

  Future<int> sumReceived({DateTime? from, DateTime? to}) async {
    final payments = await getAll(from: from, to: to);
    return payments.fold<int>(0, (sum, p) => sum + p.amount);
  }

  int? get _restaurantId {
    final user = TenantContext.currentUser;
    return user?.userRole == UserRole.restaurant ? user?.restaurantId : null;
  }
}

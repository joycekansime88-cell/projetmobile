import '../../../core/database/database_helper.dart';
import '../../../core/utils/date_utils.dart';
import '../../auth/domain/auth_models.dart';
import '../../orders/domain/order_models.dart';
import '../domain/customer.dart';

class CustomerRepository {
  final DatabaseHelper _dbHelper;

  CustomerRepository({DatabaseHelper? dbHelper})
    : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<List<Customer>> getCustomers({String? query}) async {
    final restaurantId = _restaurantId;
    if (restaurantId == null) return [];
    final db = await _dbHelper.database;
    if (query == null || query.trim().isEmpty) {
      final rows = await db.query(
        'customers',
        where: 'restaurant_id = ?',
        whereArgs: [restaurantId],
        orderBy: 'name ASC',
      );
      return rows.map(Customer.fromMap).toList();
    }
    final q = '%${query.trim()}%';
    final rows = await db.query(
      'customers',
      where: 'restaurant_id = ? AND (name LIKE ? OR phone LIKE ? OR address LIKE ?)',
      whereArgs: [restaurantId, q, q, q],
      orderBy: 'name ASC',
    );
    return rows.map(Customer.fromMap).toList();
  }

  Future<Customer?> getById(int id) async {
    final restaurantId = _restaurantId;
    if (restaurantId == null) return null;
    final db = await _dbHelper.database;
    final rows = await db.query(
      'customers',
      where: 'id = ? AND restaurant_id = ?',
      whereArgs: [id, restaurantId],
    );
    if (rows.isEmpty) return null;
    return Customer.fromMap(rows.first);
  }

  Future<int> insert(Customer customer) async {
    final restaurantId = TenantContext.requireRestaurantId();
    final db = await _dbHelper.database;
    return db.insert('customers', {
      ...customer.toMap(),
      'restaurant_id': restaurantId,
    });
  }

  Future<void> update(Customer customer) async {
    final restaurantId = TenantContext.requireRestaurantId();
    final db = await _dbHelper.database;
    final updated = customer.copyWith(
      updatedAt: AppDateUtils.toSql(DateTime.now()),
    );
    await db.update(
      'customers',
      updated.toMap()..remove('id'),
      where: 'id = ? AND restaurant_id = ?',
      whereArgs: [customer.id, restaurantId],
    );
  }

  Future<void> delete(int id) async {
    final restaurantId = TenantContext.requireRestaurantId();
    final db = await _dbHelper.database;
    await db.delete(
      'customers',
      where: 'id = ? AND restaurant_id = ?',
      whereArgs: [id, restaurantId],
    );
  }

  Future<List<Order>> getOrderHistory(int customerId) async {
    final restaurantId = _restaurantId;
    if (restaurantId == null) return [];
    final db = await _dbHelper.database;
    final rows = await db.query(
      'orders',
      where: 'customer_id = ? AND restaurant_id = ?',
      whereArgs: [customerId, restaurantId],
      orderBy: 'created_at DESC',
    );
    return rows.map((m) => Order.fromMap(m)).toList();
  }

  int? get _restaurantId {
    final user = TenantContext.currentUser;
    return user?.userRole == UserRole.restaurant ? user?.restaurantId : null;
  }
}

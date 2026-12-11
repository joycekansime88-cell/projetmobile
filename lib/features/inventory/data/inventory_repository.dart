import '../../../core/database/database_helper.dart';
import '../../../core/utils/date_utils.dart';
import '../../auth/domain/auth_models.dart';
import '../domain/inventory_models.dart';

class InventoryRepository {
  final DatabaseHelper _dbHelper;

  InventoryRepository({DatabaseHelper? dbHelper})
    : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<List<Ingredient>> getIngredients({bool lowOnly = false}) async {
    final restaurantId = _restaurantId;
    if (restaurantId == null) return [];
    final db = await _dbHelper.database;
    final rows = await db.query(
      'ingredients',
      where: 'restaurant_id = ?',
      whereArgs: [restaurantId],
      orderBy: 'name ASC',
    );
    final list = rows.map(Ingredient.fromMap).toList();
    if (lowOnly) return list.where((i) => i.isLow).toList();
    return list;
  }

  Future<int> countLowStock() async {
    final ingredients = await getIngredients(lowOnly: true);
    return ingredients.length;
  }

  Future<int> insertIngredient(Ingredient ingredient) async {
    final restaurantId = TenantContext.requireRestaurantId();
    final db = await _dbHelper.database;
    return db.insert('ingredients', {
      ...ingredient.toMap(),
      'restaurant_id': restaurantId,
    });
  }

  Future<void> updateIngredient(Ingredient ingredient) async {
    final restaurantId = TenantContext.requireRestaurantId();
    final db = await _dbHelper.database;
    final changed = await db.update(
      'ingredients',
      ingredient.toMap()..remove('id'),
      where: 'id = ? AND restaurant_id = ?',
      whereArgs: [ingredient.id, restaurantId],
    );
    if (changed == 0) throw StateError('Ingrédient introuvable.');
  }

  Future<void> deleteIngredient(int id) async {
    final restaurantId = TenantContext.requireRestaurantId();
    final db = await _dbHelper.database;
    final deleted = await db.delete(
      'ingredients',
      where: 'id = ? AND restaurant_id = ?',
      whereArgs: [id, restaurantId],
    );
    if (deleted == 0) throw StateError('Ingrédient introuvable.');
  }

  Future<void> addStockMovement({
    required int ingredientId,
    required String type,
    required double quantity,
    String? reason,
    int? orderId,
  }) async {
    final restaurantId = TenantContext.requireRestaurantId();
    final db = await _dbHelper.database;
    final now = AppDateUtils.toSql(DateTime.now());
    await db.transaction((txn) async {
      final rows = await txn.query(
        'ingredients',
        where: 'id = ? AND restaurant_id = ?',
        whereArgs: [ingredientId, restaurantId],
      );
      if (rows.isEmpty) throw Exception('Ingrédient introuvable');
      final current = (rows.first['quantity'] as num).toDouble();
      final next = type == 'entree' ? current + quantity : current - quantity;
      if (next < 0) {
        throw Exception('Stock insuffisant');
      }
      await txn.update(
        'ingredients',
        {'quantity': next},
        where: 'id = ? AND restaurant_id = ?',
        whereArgs: [ingredientId, restaurantId],
      );
      await txn.insert('stock_movements', {
        'ingredient_id': ingredientId,
        'type': type,
        'quantity': quantity,
        'reason': reason,
        'order_id': orderId,
        'created_at': now,
      });
    });
  }

  Future<List<StockMovement>> getMovements({int? ingredientId}) async {
    final restaurantId = _restaurantId;
    if (restaurantId == null) return [];
    final db = await _dbHelper.database;
    final rows = await db.rawQuery('''
      SELECT m.*, i.name AS ingredient_name
      FROM stock_movements m
      JOIN ingredients i ON i.id = m.ingredient_id
      WHERE i.restaurant_id = ?
      ${ingredientId != null ? 'AND m.ingredient_id = ?' : ''}
      ORDER BY m.created_at DESC
      LIMIT 200
    ''', ingredientId != null ? [restaurantId, ingredientId] : [restaurantId]);
    return rows.map(StockMovement.fromMap).toList();
  }

  Future<List<RecipeLine>> getRecipe(int productId) async {
    final restaurantId = _restaurantId;
    if (restaurantId == null) return [];
    final db = await _dbHelper.database;
    final rows = await db.rawQuery(
      '''
      SELECT r.*, i.name AS ingredient_name, i.unit
      FROM recipes r
      JOIN ingredients i ON i.id = r.ingredient_id
      JOIN products p ON p.id = r.product_id
      WHERE r.product_id = ? AND p.restaurant_id = ? AND i.restaurant_id = ?
    ''',
      [productId, restaurantId, restaurantId],
    );
    return rows.map(RecipeLine.fromMap).toList();
  }

  int? get _restaurantId {
    final user = TenantContext.currentUser;
    return user?.userRole == UserRole.restaurant ? user?.restaurantId : null;
  }
}

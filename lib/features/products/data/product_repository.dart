import 'package:sqflite/sqflite.dart';

import '../../../core/database/database_helper.dart';
import '../../../core/utils/date_utils.dart';
import '../../auth/domain/auth_models.dart';
import '../domain/product_models.dart';

class ProductRepository {
  final DatabaseHelper _dbHelper;

  ProductRepository({DatabaseHelper? dbHelper})
    : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  int? get _restaurantId {
    final user = TenantContext.currentUser;
    return user?.userRole == UserRole.restaurant ? user?.restaurantId : null;
  }

  Future<List<ProductCategory>> getCategories() async {
    final restaurantId = _restaurantId;
    if (restaurantId == null) return [];
    final db = await _dbHelper.database;
    final rows = await db.query(
      'categories',
      where: 'restaurant_id = ?',
      whereArgs: [restaurantId],
      orderBy: 'name ASC',
    );
    return rows.map(ProductCategory.fromMap).toList();
  }

  Future<int> insertCategory(ProductCategory category) async {
    final restaurantId = TenantContext.requireRestaurantId();
    final db = await _dbHelper.database;
    return db.insert('categories', {
      ...category.toMap(),
      'restaurant_id': restaurantId,
    });
  }

  Future<void> updateCategory(ProductCategory category) async {
    final restaurantId = TenantContext.requireRestaurantId();
    if (category.id == null) throw ArgumentError('Catégorie sans identifiant.');
    final db = await _dbHelper.database;
    final changed = await db.update(
      'categories',
      category.toMap()..remove('id'),
      where: 'id = ? AND restaurant_id = ?',
      whereArgs: [category.id, restaurantId],
    );
    if (changed == 0) throw StateError('Catégorie introuvable.');
  }

  Future<void> deleteCategory(int id) async {
    final restaurantId = TenantContext.requireRestaurantId();
    final db = await _dbHelper.database;
    final changed = await db.delete(
      'categories',
      where: 'id = ? AND restaurant_id = ?',
      whereArgs: [id, restaurantId],
    );
    if (changed == 0) throw StateError('Catégorie introuvable.');
  }

  Future<List<ProductExtra>> getExtras({bool availableOnly = false}) async {
    final restaurantId = _restaurantId;
    if (restaurantId == null) return [];
    final db = await _dbHelper.database;
    final rows = await db.query(
      'extras',
      where: availableOnly
          ? 'restaurant_id = ? AND is_available = 1'
          : 'restaurant_id = ?',
      whereArgs: [restaurantId],
      orderBy: 'name ASC',
    );
    return rows.map(ProductExtra.fromMap).toList();
  }

  Future<int> insertExtra({required String name, required int price}) async {
    final restaurantId = TenantContext.requireRestaurantId();
    if (name.trim().isEmpty || price < 0) {
      throw ArgumentError('Nom et prix de supplément valides obligatoires.');
    }
    final db = await _dbHelper.database;
    return db.insert('extras', {
      'restaurant_id': restaurantId,
      'name': name.trim(),
      'price': price,
      'is_available': 1,
    });
  }

  Future<void> updateExtra({
    required int id,
    required String name,
    required int price,
    required bool isAvailable,
  }) async {
    final restaurantId = TenantContext.requireRestaurantId();
    if (name.trim().isEmpty || price < 0) {
      throw ArgumentError('Nom et prix de supplément valides obligatoires.');
    }
    final db = await _dbHelper.database;
    final changed = await db.update(
      'extras',
      {
        'name': name.trim(),
        'price': price,
        'is_available': isAvailable ? 1 : 0,
      },
      where: 'id = ? AND restaurant_id = ?',
      whereArgs: [id, restaurantId],
    );
    if (changed == 0) throw StateError('Supplément introuvable.');
  }

  Future<void> deleteExtra(int id) async {
    final restaurantId = TenantContext.requireRestaurantId();
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      final extras = await txn.query(
        'extras',
        columns: ['id'],
        where: 'id = ? AND restaurant_id = ?',
        whereArgs: [id, restaurantId],
        limit: 1,
      );
      if (extras.isEmpty) throw StateError('Supplément introuvable.');
      await txn.delete(
        'product_extras',
        where: 'extra_id = ?',
        whereArgs: [id],
      );
      await txn.delete(
        'extras',
        where: 'id = ? AND restaurant_id = ?',
        whereArgs: [id, restaurantId],
      );
    });
  }

  Future<List<Product>> getProducts({
    String? query,
    int? categoryId,
    bool? availableOnly,
  }) async {
    final restaurantId = _restaurantId;
    if (restaurantId == null) return [];
    final db = await _dbHelper.database;
    final where = <String>['p.restaurant_id = ?'];
    final args = <Object?>[restaurantId];

    if (query != null && query.trim().isNotEmpty) {
      where.add('(p.name LIKE ? OR p.description LIKE ?)');
      final q = '%${query.trim()}%';
      args.addAll([q, q]);
    }
    if (categoryId != null) {
      where.add('p.category_id = ?');
      args.add(categoryId);
    }
    if (availableOnly == true) {
      where.add('p.is_available = 1');
    }

    final rows = await db.rawQuery('''
      SELECT p.*, c.name AS category_name
      FROM products p
      LEFT JOIN categories c ON c.id = p.category_id
      WHERE ${where.join(' AND ')}
      ORDER BY p.name ASC
    ''', args);

    final products = <Product>[];
    for (final row in rows) {
      final id = row['id'] as int;
      final sizes = await getSizes(id);
      final extras = await getProductExtras(id);
      products.add(Product.fromMap(row, sizes: sizes, extras: extras));
    }
    return products;
  }

  Future<Product?> getProduct(int id) async {
    final restaurantId = _restaurantId;
    if (restaurantId == null) return null;
    final db = await _dbHelper.database;
    final rows = await db.rawQuery(
      '''
      SELECT p.*, c.name AS category_name
      FROM products p
      LEFT JOIN categories c ON c.id = p.category_id
      WHERE p.id = ? AND p.restaurant_id = ?
      LIMIT 1
    ''',
      [id, restaurantId],
    );
    if (rows.isEmpty) return null;
    final sizes = await getSizes(id);
    final extras = await getProductExtras(id);
    return Product.fromMap(rows.first, sizes: sizes, extras: extras);
  }

  Future<List<ProductSizePrice>> getSizes(int productId) async {
    final restaurantId = _restaurantId;
    if (restaurantId == null) return [];
    final db = await _dbHelper.database;
    final rows = await db.rawQuery(
      '''
      SELECT ps.*
      FROM product_sizes ps
      JOIN products p ON p.id = ps.product_id
      WHERE ps.product_id = ? AND p.restaurant_id = ?
      ORDER BY CASE ps.size
        WHEN 'petite' THEN 1 WHEN 'moyenne' THEN 2 ELSE 3 END
    ''',
      [productId, restaurantId],
    );
    return rows.map(ProductSizePrice.fromMap).toList();
  }

  Future<List<ProductExtra>> getProductExtras(int productId) async {
    final restaurantId = _restaurantId;
    if (restaurantId == null) return [];
    final db = await _dbHelper.database;
    final rows = await db.rawQuery(
      '''
      SELECT e.*
      FROM extras e
      JOIN product_extras pe ON pe.extra_id = e.id
      JOIN products p ON p.id = pe.product_id
      WHERE p.id = ? AND p.restaurant_id = ? AND e.restaurant_id = ?
      ORDER BY e.name
    ''',
      [productId, restaurantId, restaurantId],
    );
    return rows.map(ProductExtra.fromMap).toList();
  }

  Future<void> _saveProductExtras(
    DatabaseExecutor executor,
    int productId,
    int restaurantId,
    List<ProductExtra> extras,
  ) async {
    for (final extra in extras) {
      final rows = await executor.query(
        'extras',
        columns: ['id'],
        where: 'id = ? AND restaurant_id = ?',
        whereArgs: [extra.id, restaurantId],
        limit: 1,
      );
      if (rows.isEmpty) throw StateError('Supplément introuvable.');
    }
    await executor.delete(
      'product_extras',
      where: 'product_id = ?',
      whereArgs: [productId],
    );
    for (final extra in extras) {
      await executor.insert('product_extras', {
        'product_id': productId,
        'extra_id': extra.id,
      });
    }
  }

  Future<int> insertProduct(
    Product product,
    List<ProductSizePrice> sizes,
  ) async {
    final restaurantId = TenantContext.requireRestaurantId();
    final db = await _dbHelper.database;
    return db.transaction((txn) async {
      final categories = await txn.query(
        'categories',
        columns: ['id'],
        where: 'id = ? AND restaurant_id = ?',
        whereArgs: [product.categoryId, restaurantId],
        limit: 1,
      );
      if (categories.isEmpty) throw StateError('Catégorie introuvable.');
      final id = await txn.insert('products', {
        ...product.toMap(),
        'restaurant_id': restaurantId,
      });
      for (final size in sizes) {
        await txn.insert('product_sizes', size.copyWithProductId(id).toMap());
      }
      await _saveProductExtras(txn, id, restaurantId, product.extras);
      return id;
    });
  }

  Future<void> updateProduct(
    Product product,
    List<ProductSizePrice> sizes,
  ) async {
    final restaurantId = TenantContext.requireRestaurantId();
    if (product.id == null) throw ArgumentError('Produit sans identifiant.');
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      final categories = await txn.query(
        'categories',
        columns: ['id'],
        where: 'id = ? AND restaurant_id = ?',
        whereArgs: [product.categoryId, restaurantId],
        limit: 1,
      );
      if (categories.isEmpty) throw StateError('Catégorie introuvable.');
      final changed = await txn.update(
        'products',
        {
          ...product
              .copyWith(updatedAt: AppDateUtils.toSql(DateTime.now()))
              .toMap(),
          'restaurant_id': restaurantId,
        }..remove('id'),
        where: 'id = ? AND restaurant_id = ?',
        whereArgs: [product.id, restaurantId],
      );
      if (changed == 0) throw StateError('Produit introuvable.');
      await txn.delete(
        'product_sizes',
        where: 'product_id = ?',
        whereArgs: [product.id],
      );
      for (final size in sizes) {
        await txn.insert(
          'product_sizes',
          size.copyWithProductId(product.id!).toMap()..remove('id'),
        );
      }
      await _saveProductExtras(txn, product.id!, restaurantId, product.extras);
    });
  }

  Future<void> deleteProduct(int id) async {
    final restaurantId = TenantContext.requireRestaurantId();
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      final products = await txn.query(
        'products',
        columns: ['id'],
        where: 'id = ? AND restaurant_id = ?',
        whereArgs: [id, restaurantId],
        limit: 1,
      );
      if (products.isEmpty) throw StateError('Produit introuvable.');
      await txn.delete(
        'product_extras',
        where: 'product_id = ?',
        whereArgs: [id],
      );
      await txn.delete(
        'products',
        where: 'id = ? AND restaurant_id = ?',
        whereArgs: [id, restaurantId],
      );
    });
  }

  Future<int> countAvailable() async {
    final restaurantId = _restaurantId;
    if (restaurantId == null) return 0;
    final db = await _dbHelper.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM products WHERE is_available = 1 AND restaurant_id = ?',
      [restaurantId],
    );
    return _firstInt(result) ?? 0;
  }
}

extension on ProductSizePrice {
  ProductSizePrice copyWithProductId(int productId) =>
      ProductSizePrice(id: id, productId: productId, size: size, price: price);
}

int? _firstInt(List<Map<String, Object?>> list) {
  if (list.isEmpty) return null;
  final value = list.first.values.first;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return null;
}

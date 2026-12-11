import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart'
    show databaseFactoryFfi, sqfliteFfiInit;
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart'
    show databaseFactoryFfiWeb;

import '../constants/app_constants.dart';
import 'seed_data.dart';
import '../utils/date_utils.dart';

class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  static Future<void> initPlatform() async {
    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWeb;
    } else if (defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
  }

  Future<Database> _initDb() async {
    final String path;

    if (kIsWeb) {
      path = AppConstants.dbName;
    } else {
      final dir = await getApplicationDocumentsDirectory();
      path = p.join(dir.path, AppConstants.dbName);
    }

    return openDatabase(
      path,
      version: AppConstants.dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE restaurants (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        address TEXT NOT NULL,
        phone TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        restaurant_id INTEGER,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        phone TEXT,
        password_hash TEXT NOT NULL,
        role TEXT NOT NULL CHECK(role IN ('client','restaurant','livreur')),
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (restaurant_id) REFERENCES restaurants(id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE delivery_assignments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_id INTEGER NOT NULL,
        courier_id INTEGER NOT NULL,
        assigned_at TEXT NOT NULL,
        completed_at TEXT,
        FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE,
        FOREIGN KEY (courier_id) REFERENCES users(id) ON DELETE RESTRICT
      )
    ''');
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        restaurant_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        description TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (restaurant_id) REFERENCES restaurants(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        restaurant_id INTEGER NOT NULL,
        category_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        description TEXT,
        image_path TEXT,
        is_available INTEGER NOT NULL DEFAULT 1,
        ingredients_text TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE CASCADE,
        FOREIGN KEY (restaurant_id) REFERENCES restaurants(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE product_sizes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id INTEGER NOT NULL,
        size TEXT NOT NULL,
        price INTEGER NOT NULL,
        UNIQUE(product_id, size),
        FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE extras (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        restaurant_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        price INTEGER NOT NULL DEFAULT 0,
        is_available INTEGER NOT NULL DEFAULT 1,
        UNIQUE(restaurant_id, name),
        FOREIGN KEY (restaurant_id) REFERENCES restaurants(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE product_extras (
        product_id INTEGER NOT NULL,
        extra_id INTEGER NOT NULL,
        PRIMARY KEY(product_id, extra_id),
        FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE,
        FOREIGN KEY (extra_id) REFERENCES extras(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE ingredients (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        restaurant_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        quantity REAL NOT NULL DEFAULT 0,
        unit TEXT NOT NULL,
        alert_threshold REAL NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        UNIQUE(restaurant_id, name),
        FOREIGN KEY (restaurant_id) REFERENCES restaurants(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE recipes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id INTEGER NOT NULL,
        ingredient_id INTEGER NOT NULL,
        quantity_needed REAL NOT NULL,
        UNIQUE(product_id, ingredient_id),
        FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE,
        FOREIGN KEY (ingredient_id) REFERENCES ingredients(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE customers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        restaurant_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        phone TEXT,
        address TEXT,
        notes TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (restaurant_id) REFERENCES restaurants(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE orders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        restaurant_id INTEGER NOT NULL,
        customer_user_id INTEGER,
        courier_id INTEGER,
        order_number TEXT NOT NULL UNIQUE,
        customer_id INTEGER,
        customer_name TEXT,
        customer_phone TEXT,
        consumption_mode TEXT NOT NULL,
        status TEXT NOT NULL,
        subtotal INTEGER NOT NULL DEFAULT 0,
        discount INTEGER NOT NULL DEFAULT 0,
        delivery_fee INTEGER NOT NULL DEFAULT 0,
        total INTEGER NOT NULL DEFAULT 0,
        paid_amount INTEGER NOT NULL DEFAULT 0,
        notes TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (customer_id) REFERENCES customers(id) ON DELETE SET NULL,
        FOREIGN KEY (restaurant_id) REFERENCES restaurants(id) ON DELETE CASCADE,
        FOREIGN KEY (customer_user_id) REFERENCES users(id) ON DELETE SET NULL,
        FOREIGN KEY (courier_id) REFERENCES users(id) ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE order_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_id INTEGER NOT NULL,
        product_id INTEGER,
        product_name TEXT NOT NULL,
        size TEXT NOT NULL,
        unit_price INTEGER NOT NULL,
        quantity INTEGER NOT NULL,
        extras TEXT,
        notes TEXT,
        line_total INTEGER NOT NULL,
        FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE,
        FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE payments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_id INTEGER NOT NULL,
        amount INTEGER NOT NULL,
        method TEXT NOT NULL,
        status TEXT NOT NULL,
        notes TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE stock_movements (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        ingredient_id INTEGER NOT NULL,
        type TEXT NOT NULL,
        quantity REAL NOT NULL,
        reason TEXT,
        order_id INTEGER,
        created_at TEXT NOT NULL,
        FOREIGN KEY (ingredient_id) REFERENCES ingredients(id) ON DELETE CASCADE,
        FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE settings (
        restaurant_id INTEGER NOT NULL,
        key TEXT NOT NULL,
        value TEXT NOT NULL,
        PRIMARY KEY (restaurant_id, key),
        FOREIGN KEY (restaurant_id) REFERENCES restaurants(id) ON DELETE CASCADE
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_products_category ON products(category_id)',
    );
    await db.execute(
      'CREATE INDEX idx_products_restaurant ON products(restaurant_id)',
    );
    await db.execute(
      'CREATE INDEX idx_categories_restaurant ON categories(restaurant_id)',
    );
    await db.execute(
      'CREATE INDEX idx_orders_restaurant ON orders(restaurant_id)',
    );
    await db.execute(
      'CREATE INDEX idx_orders_customer_user ON orders(customer_user_id)',
    );
    await db.execute('CREATE INDEX idx_orders_courier ON orders(courier_id)');
    await db.execute(
      'CREATE INDEX idx_customers_restaurant ON customers(restaurant_id)',
    );
    await db.execute(
      'CREATE INDEX idx_ingredients_restaurant ON ingredients(restaurant_id)',
    );
    await db.execute('CREATE INDEX idx_orders_status ON orders(status)');
    await db.execute('CREATE INDEX idx_orders_created ON orders(created_at)');
    await db.execute(
      'CREATE INDEX idx_order_items_order ON order_items(order_id)',
    );
    await db.execute('CREATE INDEX idx_payments_order ON payments(order_id)');
    await db.execute(
      'CREATE INDEX idx_stock_movements_ingredient ON stock_movements(ingredient_id)',
    );

    await SeedData.seed(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      final now = AppDateUtils.toSql(DateTime.now());
      await db.execute('''CREATE TABLE restaurants (
        id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL,
        address TEXT NOT NULL DEFAULT '', phone TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL, updated_at TEXT NOT NULL)''');
      final restaurantId = await db.insert('restaurants', {
        'name': AppConstants.defaultPizzeriaName,
        'address': 'Adresse à compléter',
        'phone': '+243 800 000 000',
        'created_at': now,
        'updated_at': now,
      });
      await db.execute(
        'ALTER TABLE categories ADD COLUMN restaurant_id INTEGER',
      );
      await db.execute('ALTER TABLE products ADD COLUMN restaurant_id INTEGER');
      await db.execute(
        'ALTER TABLE ingredients ADD COLUMN restaurant_id INTEGER',
      );
      await db.execute('ALTER TABLE orders ADD COLUMN restaurant_id INTEGER');
      await db.execute(
        'ALTER TABLE orders ADD COLUMN customer_user_id INTEGER',
      );
      await db.execute('ALTER TABLE orders ADD COLUMN courier_id INTEGER');
      await db.rawUpdate('UPDATE categories SET restaurant_id = ?', [
        restaurantId,
      ]);
      await db.rawUpdate('UPDATE products SET restaurant_id = ?', [
        restaurantId,
      ]);
      await db.rawUpdate('UPDATE ingredients SET restaurant_id = ?', [
        restaurantId,
      ]);
      await db.rawUpdate('UPDATE orders SET restaurant_id = ?', [restaurantId]);
      await db.execute('''CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT, restaurant_id INTEGER, name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE, phone TEXT, password_hash TEXT NOT NULL,
        role TEXT NOT NULL, is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL, updated_at TEXT NOT NULL)''');
      await db.execute(
        '''CREATE TABLE delivery_assignments (
        id INTEGER PRIMARY KEY AUTOINCREMENT, order_id INTEGER NOT NULL,
        courier_id INTEGER NOT NULL, assigned_at TEXT NOT NULL, completed_at TEXT)''',
      );
      await db.execute('''CREATE TABLE extras (
        id INTEGER PRIMARY KEY AUTOINCREMENT, restaurant_id INTEGER NOT NULL,
        name TEXT NOT NULL, price INTEGER NOT NULL DEFAULT 0,
        is_available INTEGER NOT NULL DEFAULT 1)''');
      await db.execute('''CREATE TABLE product_extras (
        product_id INTEGER NOT NULL, extra_id INTEGER NOT NULL,
        PRIMARY KEY(product_id, extra_id))''');
      final pass = sha256.convert(utf8.encode('demo123')).toString();
      await db.insert('users', {
        'restaurant_id': restaurantId,
        'name': 'Administrateur démo',
        'email': 'admin@pizzahouse.cd',
        'phone': '+243 800 000 000',
        'password_hash': pass,
        'role': 'restaurant',
        'is_active': 1,
        'created_at': now,
        'updated_at': now,
      });
    }
    if (oldVersion < 3) {
      final restaurantRows = await db.query(
        'restaurants',
        columns: ['id'],
        orderBy: 'id',
        limit: 1,
      );
      final restaurantId = restaurantRows.first['id'] as int;
      await db.execute(
        'ALTER TABLE customers ADD COLUMN restaurant_id INTEGER REFERENCES restaurants(id) ON DELETE CASCADE',
      );
      await db.rawUpdate(
        'UPDATE customers SET restaurant_id = ? WHERE restaurant_id IS NULL',
        [restaurantId],
      );
      await db.execute('''
        CREATE TABLE settings_v3 (
          restaurant_id INTEGER NOT NULL,
          key TEXT NOT NULL,
          value TEXT NOT NULL,
          PRIMARY KEY (restaurant_id, key),
          FOREIGN KEY (restaurant_id) REFERENCES restaurants(id) ON DELETE CASCADE
        )
      ''');
      await db.rawInsert(
        '''
        INSERT INTO settings_v3 (restaurant_id, key, value)
        SELECT ?, key, value FROM settings
      ''',
        [restaurantId],
      );
      final restaurants = await db.query(
        'restaurants',
        columns: ['id', 'name', 'address', 'phone'],
      );
      for (final restaurant in restaurants) {
        final id = restaurant['id'] as int;
        final defaults = {
          'pizzeria_name': restaurant['name'] as String,
          'address': restaurant['address'] as String,
          'phone': restaurant['phone'] as String,
          'currency': AppConstants.currency,
          'delivery_fee': AppConstants.defaultDeliveryFee.toString(),
          'receipt_footer': 'Merci de votre visite !',
          'logo_path': '',
        };
        for (final entry in defaults.entries) {
          await db.insert('settings_v3', {
            'restaurant_id': id,
            'key': entry.key,
            'value': entry.value,
          }, conflictAlgorithm: ConflictAlgorithm.ignore);
        }
      }
      await db.execute('DROP TABLE settings');
      await db.execute('ALTER TABLE settings_v3 RENAME TO settings');
      await db.execute(
        'CREATE INDEX idx_products_restaurant ON products(restaurant_id)',
      );
      await db.execute(
        'CREATE INDEX idx_categories_restaurant ON categories(restaurant_id)',
      );
      await db.execute(
        'CREATE INDEX idx_orders_restaurant ON orders(restaurant_id)',
      );
      await db.execute(
        'CREATE INDEX idx_orders_customer_user ON orders(customer_user_id)',
      );
      await db.execute('CREATE INDEX idx_orders_courier ON orders(courier_id)');
      await db.execute(
        'CREATE INDEX idx_customers_restaurant ON customers(restaurant_id)',
      );
      await db.execute(
        'CREATE INDEX idx_ingredients_restaurant ON ingredients(restaurant_id)',
      );
    }
  }

  Future<void> close() async {
    final db = _db;
    if (db != null) {
      await db.close();
      _db = null;
    }
  }
}

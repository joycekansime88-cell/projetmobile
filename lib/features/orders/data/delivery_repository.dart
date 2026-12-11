import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/utils/date_utils.dart';
import '../../auth/domain/auth_models.dart';

class DeliveryRepository {
  final DatabaseHelper _dbHelper;

  DeliveryRepository({DatabaseHelper? dbHelper})
    : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<List<Map<String, Object?>>> getAvailableCouriers() async {
    final restaurantId = TenantContext.requireRestaurantId();
    final db = await _dbHelper.database;
    return db.rawQuery(
      '''
      SELECT u.id, u.name, u.email, u.phone
      FROM users u
      WHERE u.restaurant_id = ? AND u.role = ? AND u.is_active = 1
        AND NOT EXISTS (
          SELECT 1 FROM orders o
          WHERE o.courier_id = u.id
            AND o.status IN (?, ?)
        )
      ORDER BY u.name
    ''',
      [
        restaurantId,
        UserRole.livreur.name,
        OrderStatus.ready,
        OrderStatus.delivering,
      ],
    );
  }

  Future<List<Map<String, Object?>>> getUnassignedReadyOrders() async {
    final restaurantId = TenantContext.requireRestaurantId();
    final db = await _dbHelper.database;
    return db.query(
      'orders',
      where: 'restaurant_id = ? AND status = ? AND courier_id IS NULL AND consumption_mode = ?',
      whereArgs: [restaurantId, OrderStatus.ready, ConsumptionMode.delivery],
      orderBy: 'created_at ASC',
    );
  }

  Future<List<Map<String, Object?>>> getCourierOrders() async {
    final user = TenantContext.currentUser;
    if (user?.userRole != UserRole.livreur) {
      throw StateError('Cette page est réservée aux livreurs.');
    }
    final db = await _dbHelper.database;
    return db.rawQuery(
      '''
      SELECT o.*, r.name AS restaurant_name
      FROM orders o
      JOIN restaurants r ON r.id = o.restaurant_id
      WHERE o.courier_id = ? AND o.restaurant_id = ?
      ORDER BY o.created_at DESC
    ''',
      [user!.id, user.restaurantId],
    );
  }

  Future<void> createCourier({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    final restaurantId = TenantContext.requireRestaurantId();
    if (name.trim().isEmpty || !email.trim().contains('@')) {
      throw ArgumentError('Nom et adresse e-mail valides obligatoires.');
    }
    if (password.length < 6) {
      throw ArgumentError(
        'Le mot de passe doit contenir au moins 6 caractères.',
      );
    }
    final db = await _dbHelper.database;
    final now = AppDateUtils.toSql(DateTime.now());
    await db.insert('users', {
      'restaurant_id': restaurantId,
      'name': name.trim(),
      'email': email.trim().toLowerCase(),
      'phone': phone.trim(),
      'password_hash': sha256.convert(utf8.encode(password)).toString(),
      'role': UserRole.livreur.name,
      'is_active': 1,
      'created_at': now,
      'updated_at': now,
    });
  }

  Future<void> assignOrder({
    required int orderId,
    required int courierId,
  }) async {
    final restaurantId = TenantContext.requireRestaurantId();
    final db = await _dbHelper.database;
    final now = AppDateUtils.toSql(DateTime.now());
    await db.transaction((txn) async {
      final orders = await txn.query(
        'orders',
        columns: ['id'],
        where: 'id = ? AND restaurant_id = ? AND status = ? AND courier_id IS NULL AND consumption_mode = ?',
        whereArgs: [
          orderId,
          restaurantId,
          OrderStatus.ready,
          ConsumptionMode.delivery,
        ],
        limit: 1,
      );
      if (orders.isEmpty) {
        throw StateError('La commande n’est plus disponible à l’affectation.');
      }

      final couriers = await txn.query(
        'users',
        columns: ['id'],
        where: 'id = ? AND restaurant_id = ? AND role = ? AND is_active = 1',
        whereArgs: [courierId, restaurantId, UserRole.livreur.name],
        limit: 1,
      );
      if (couriers.isEmpty) throw StateError('Livreur introuvable.');

      final activeOrders = await txn.query(
        'orders',
        columns: ['id'],
        where: 'courier_id = ? AND status IN (?, ?)',
        whereArgs: [courierId, OrderStatus.ready, OrderStatus.delivering],
        limit: 1,
      );
      if (activeOrders.isNotEmpty) {
        throw StateError('Ce livreur est déjà affecté à une livraison.');
      }

      await txn.update(
        'orders',
        {'courier_id': courierId, 'updated_at': now},
        where: 'id = ? AND restaurant_id = ? AND courier_id IS NULL',
        whereArgs: [orderId, restaurantId],
      );
      await txn.insert('delivery_assignments', {
        'order_id': orderId,
        'courier_id': courierId,
        'assigned_at': now,
      });
    });
  }
}

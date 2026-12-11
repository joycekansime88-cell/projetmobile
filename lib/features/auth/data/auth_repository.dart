import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/utils/date_utils.dart';
import '../domain/auth_models.dart';

class AuthRepository {
  final DatabaseHelper _dbHelper;
  AuthRepository({DatabaseHelper? dbHelper})
    : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  String _hash(String password) =>
      sha256.convert(utf8.encode(password)).toString();

  Future<void> _startSession(SessionUser user) async {
    TenantContext.setUser(user);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('session_user_id', user.id);
  }

  void _validateCredentials({
    required String name,
    required String email,
    required String password,
  }) {
    if (name.trim().isEmpty) {
      throw Exception('Le nom est obligatoire.');
    }
    if (!email.trim().contains('@')) {
      throw Exception('Adresse e-mail invalide.');
    }
    if (password.length < 6) {
      throw Exception('Le mot de passe doit contenir au moins 6 caractères.');
    }
  }

  Future<SessionUser> registerRestaurant({
    required String restaurantName,
    required String address,
    required String phone,
    required String name,
    required String email,
    required String password,
  }) async {
    _validateCredentials(name: name, email: email, password: password);
    if (restaurantName.trim().isEmpty ||
        address.trim().isEmpty ||
        phone.trim().isEmpty) {
      throw Exception('Tous les champs du restaurant sont obligatoires.');
    }
    final db = await _dbHelper.database;
    final now = AppDateUtils.toSql(DateTime.now());
    final user = await db.transaction((txn) async {
      final restaurantId = await txn.insert('restaurants', {
        'name': restaurantName,
        'address': address,
        'phone': phone,
        'created_at': now,
        'updated_at': now,
      });
      final settings = {
        'pizzeria_name': restaurantName.trim(),
        'address': address.trim(),
        'phone': phone.trim(),
        'currency': AppConstants.currency,
        'delivery_fee': AppConstants.defaultDeliveryFee.toString(),
        'receipt_footer': 'Merci de votre visite !',
        'logo_path': '',
      };
      for (final entry in settings.entries) {
        await txn.insert('settings', {
          'restaurant_id': restaurantId,
          'key': entry.key,
          'value': entry.value,
        });
      }
      final userId = await txn.insert('users', {
        'restaurant_id': restaurantId,
        'name': name,
        'email': email.trim().toLowerCase(),
        'phone': phone,
        'password_hash': _hash(password),
        'role': UserRole.restaurant.name,
        'is_active': 1,
        'created_at': now,
        'updated_at': now,
      });
      return _userById(txn, userId);
    });
    await _startSession(user);
    return user;
  }

  Future<SessionUser> registerClient({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    _validateCredentials(name: name, email: email, password: password);
    final db = await _dbHelper.database;
    final now = AppDateUtils.toSql(DateTime.now());
    final userId = await db.insert('users', {
      'name': name,
      'email': email.trim().toLowerCase(),
      'phone': phone,
      'password_hash': _hash(password),
      'role': UserRole.client.name,
      'is_active': 1,
      'created_at': now,
      'updated_at': now,
    });
    final user = await _userById(db, userId);
    await _startSession(user);
    return user;
  }

  Future<SessionUser> registerCourier({
    required int restaurantId,
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    _validateCredentials(name: name, email: email, password: password);
    if (restaurantId <= 0) throw Exception('Choisissez un restaurant.');
    final db = await _dbHelper.database;
    final restaurants = await db.query(
      'restaurants',
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [restaurantId],
      limit: 1,
    );
    if (restaurants.isEmpty) throw Exception('Restaurant introuvable.');
    final now = AppDateUtils.toSql(DateTime.now());
    final userId = await db.insert('users', {
      'restaurant_id': restaurantId,
      'name': name,
      'email': email.trim().toLowerCase(),
      'phone': phone,
      'password_hash': _hash(password),
      'role': UserRole.livreur.name,
      'is_active': 1,
      'created_at': now,
      'updated_at': now,
    });
    final user = await _userById(db, userId);
    await _startSession(user);
    return user;
  }

  Future<SessionUser> login(String email, String password) async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery(
      '''
      SELECT u.*, r.name AS restaurant_name
      FROM users u
      LEFT JOIN restaurants r ON r.id = u.restaurant_id
      WHERE LOWER(u.email) = ? AND u.password_hash = ? AND u.is_active = 1
      LIMIT 1
    ''',
      [email.trim().toLowerCase(), _hash(password)],
    );
    if (rows.isEmpty) throw Exception('Identifiants invalides.');
    final user = SessionUser.fromMap(rows.first);
    await _startSession(user);
    return user;
  }

  Future<SessionUser?> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getInt('session_user_id');
    if (id == null) return null;
    final db = await _dbHelper.database;
    final rows = await db.rawQuery(
      '''
      SELECT u.*, r.name AS restaurant_name
      FROM users u LEFT JOIN restaurants r ON r.id = u.restaurant_id
      WHERE u.id = ? AND u.is_active = 1 LIMIT 1
    ''',
      [id],
    );
    if (rows.isEmpty) {
      await logout();
      return null;
    }
    final user = SessionUser.fromMap(rows.first);
    TenantContext.setUser(user);
    return user;
  }

  Future<void> logout() async {
    TenantContext.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('session_user_id');
  }

  Future<SessionUser> _userById(DatabaseExecutor executor, int id) async {
    final rows = await executor.rawQuery(
      '''
      SELECT u.*, r.name AS restaurant_name
      FROM users u LEFT JOIN restaurants r ON r.id = u.restaurant_id
      WHERE u.id = ? LIMIT 1
    ''',
      [id],
    );
    if (rows.isEmpty) throw Exception('Utilisateur introuvable.');
    return SessionUser.fromMap(rows.first);
  }
}

import 'package:sqflite/sqflite.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/database_helper.dart';
import '../../auth/domain/auth_models.dart';

class AppSettings {
  final String pizzeriaName;
  final String address;
  final String phone;
  final String currency;
  final int deliveryFee;
  final String receiptFooter;
  final String logoPath;

  const AppSettings({
    required this.pizzeriaName,
    required this.address,
    required this.phone,
    required this.currency,
    required this.deliveryFee,
    required this.receiptFooter,
    required this.logoPath,
  });

  factory AppSettings.defaults() => const AppSettings(
    pizzeriaName: AppConstants.defaultPizzeriaName,
    address: '',
    phone: '',
    currency: AppConstants.currency,
    deliveryFee: AppConstants.defaultDeliveryFee,
    receiptFooter: 'Merci de votre visite !',
    logoPath: '',
  );

  AppSettings copyWith({
    String? pizzeriaName,
    String? address,
    String? phone,
    String? currency,
    int? deliveryFee,
    String? receiptFooter,
    String? logoPath,
  }) {
    return AppSettings(
      pizzeriaName: pizzeriaName ?? this.pizzeriaName,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      currency: currency ?? this.currency,
      deliveryFee: deliveryFee ?? this.deliveryFee,
      receiptFooter: receiptFooter ?? this.receiptFooter,
      logoPath: logoPath ?? this.logoPath,
    );
  }
}

class SettingsRepository {
  final DatabaseHelper _dbHelper;

  SettingsRepository({DatabaseHelper? dbHelper})
    : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<AppSettings> load() async {
    final user = TenantContext.currentUser;
    if (user?.userRole != UserRole.restaurant || user?.restaurantId == null) {
      return AppSettings.defaults();
    }
    final db = await _dbHelper.database;
    final rows = await db.query(
      'settings',
      where: 'restaurant_id = ?',
      whereArgs: [user!.restaurantId],
    );
    final map = {
      for (final r in rows) r['key'] as String: r['value'] as String,
    };
    return AppSettings(
      pizzeriaName: map['pizzeria_name'] ?? AppConstants.defaultPizzeriaName,
      address: map['address'] ?? '',
      phone: map['phone'] ?? '',
      currency: map['currency'] ?? AppConstants.currency,
      deliveryFee:
          int.tryParse(map['delivery_fee'] ?? '') ??
          AppConstants.defaultDeliveryFee,
      receiptFooter: map['receipt_footer'] ?? 'Merci de votre visite !',
      logoPath: map['logo_path'] ?? '',
    );
  }

  Future<void> save(AppSettings settings) async {
    final restaurantId = TenantContext.requireRestaurantId();
    final db = await _dbHelper.database;
    final entries = {
      'pizzeria_name': settings.pizzeriaName,
      'address': settings.address,
      'phone': settings.phone,
      'currency': settings.currency,
      'delivery_fee': settings.deliveryFee.toString(),
      'receipt_footer': settings.receiptFooter,
      'logo_path': settings.logoPath,
    };
    await db.transaction((txn) async {
      for (final e in entries.entries) {
        await txn.insert('settings', {
          'restaurant_id': restaurantId,
          'key': e.key,
          'value': e.value,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }
}

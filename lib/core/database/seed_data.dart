import 'package:sqflite/sqflite.dart';

import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../constants/app_constants.dart';
import '../utils/date_utils.dart';

// ProductSize is defined in app_constants.dart

/// Données de démonstration identifiées comme telles.
class SeedData {
  static Future<void> seed(Database db) async {
    final now = AppDateUtils.toSql(DateTime.now());
    final restaurantId = await db.insert('restaurants', {
      'name': AppConstants.defaultPizzeriaName,
      'address': 'Avenue du Commerce, Kinshasa',
      'phone': '+243 800 000 000',
      'created_at': now,
      'updated_at': now,
    });
    await db.insert('users', {
      'restaurant_id': restaurantId,
      'name': 'Administrateur démo',
      'email': 'admin@pizzahouse.cd',
      'phone': '+243 800 000 000',
      'password_hash': sha256.convert(utf8.encode('demo123')).toString(),
      'role': 'restaurant',
      'is_active': 1,
      'created_at': now,
      'updated_at': now,
    });

    Future<void> setting(String key, String value) async {
      await db.insert('settings', {
        'restaurant_id': restaurantId,
        'key': key,
        'value': value,
      });
    }

    await setting('pizzeria_name', AppConstants.defaultPizzeriaName);
    await setting('address', 'Avenue du Commerce, Kinshasa');
    await setting('phone', '+243 800 000 000');
    await setting('currency', AppConstants.currency);
    await setting('delivery_fee', AppConstants.defaultDeliveryFee.toString());
    await setting('receipt_footer', 'Merci de votre visite !');
    await setting('logo_path', '');

    final categories = [
      {'name': 'Classiques', 'description': 'Pizzas classiques'},
      {'name': 'Spéciales', 'description': 'Pizzas spéciales maison'},
      {'name': 'Végétariennes', 'description': 'Sans viande'},
      {'name': 'Boissons', 'description': 'Boissons et accompagnements'},
    ];

    final categoryIds = <String, int>{};
    for (final c in categories) {
      final id = await db.insert('categories', {
        ...c,
        'restaurant_id': restaurantId,
        'created_at': now,
      });
      categoryIds[c['name']!] = id;
    }

    final pizzas = [
      _PizzaSeed(
        'Margherita',
        'Classiques',
        'Tomate, mozzarella, basilic',
        'Sauce tomate, mozzarella, basilic frais',
        [8000, 12000, 16000],
      ),
      _PizzaSeed(
        'Reine',
        'Classiques',
        'Jambon, champignons, mozzarella',
        'Sauce tomate, mozzarella, jambon, champignons',
        [10000, 14000, 18000],
      ),
      _PizzaSeed(
        '4 Fromages',
        'Spéciales',
        'Mozzarella, gorgonzola, chèvre, emmental',
        'Crème, mozzarella, gorgonzola, chèvre, emmental',
        [12000, 16000, 20000],
      ),
      _PizzaSeed(
        'Pepperoni',
        'Spéciales',
        'Pepperoni épicé et mozzarella',
        'Sauce tomate, mozzarella, pepperoni',
        [11000, 15000, 19000],
      ),
      _PizzaSeed(
        'Végétarienne',
        'Végétariennes',
        'Légumes frais de saison',
        'Sauce tomate, mozzarella, poivrons, oignons, olives, champignons',
        [9000, 13000, 17000],
      ),
      _PizzaSeed(
        'Poulet',
        'Spéciales',
        'Poulet grillé et fromage',
        'Sauce tomate, mozzarella, poulet, oignons',
        [11000, 15000, 19000],
      ),
      _PizzaSeed(
        'BBQ Chicken',
        'Spéciales',
        'Poulet sauce barbecue',
        'Sauce BBQ, mozzarella, poulet, oignons rouges',
        [12000, 16000, 21000],
      ),
    ];

    final productIds = <String, int>{};
    for (final pizza in pizzas) {
      final productId = await db.insert('products', {
        'restaurant_id': restaurantId,
        'category_id': categoryIds[pizza.category]!,
        'name': pizza.name,
        'description': pizza.description,
        'image_path': null,
        'is_available': 1,
        'ingredients_text': pizza.ingredients,
        'created_at': now,
        'updated_at': now,
      });
      productIds[pizza.name] = productId;

      final sizes = [ProductSize.small, ProductSize.medium, ProductSize.large];
      for (var i = 0; i < sizes.length; i++) {
        await db.insert('product_sizes', {
          'product_id': productId,
          'size': sizes[i],
          'price': pizza.prices[i],
        });
      }
    }

    // Boisson démo
    final drinkId = await db.insert('products', {
      'restaurant_id': restaurantId,
      'category_id': categoryIds['Boissons']!,
      'name': 'Coca-Cola 33cl',
      'description': 'Boisson gazeuse',
      'image_path': null,
      'is_available': 1,
      'ingredients_text': '',
      'created_at': now,
      'updated_at': now,
    });
    await db.insert('product_sizes', {
      'product_id': drinkId,
      'size': ProductSize.medium,
      'price': 1500,
    });

    final ingredients = [
      {
        'name': 'Farine',
        'quantity': 50.0,
        'unit': 'kg',
        'alert_threshold': 10.0,
      },
      {
        'name': 'Sauce tomate',
        'quantity': 20.0,
        'unit': 'L',
        'alert_threshold': 5.0,
      },
      {
        'name': 'Mozzarella',
        'quantity': 15.0,
        'unit': 'kg',
        'alert_threshold': 3.0,
      },
      {'name': 'Jambon', 'quantity': 8.0, 'unit': 'kg', 'alert_threshold': 2.0},
      {
        'name': 'Champignons',
        'quantity': 5.0,
        'unit': 'kg',
        'alert_threshold': 1.5,
      },
      {
        'name': 'Pepperoni',
        'quantity': 4.0,
        'unit': 'kg',
        'alert_threshold': 1.0,
      },
      {'name': 'Poulet', 'quantity': 6.0, 'unit': 'kg', 'alert_threshold': 2.0},
      {
        'name': 'Basilic',
        'quantity': 2.0,
        'unit': 'kg',
        'alert_threshold': 0.5,
      },
      {
        'name': 'Fromages mixtes',
        'quantity': 5.0,
        'unit': 'kg',
        'alert_threshold': 1.0,
      },
      {
        'name': 'Légumes mixtes',
        'quantity': 8.0,
        'unit': 'kg',
        'alert_threshold': 2.0,
      },
    ];

    final ingredientIds = <String, int>{};
    for (final ing in ingredients) {
      final id = await db.insert('ingredients', {
        'restaurant_id': restaurantId,
        'name': ing['name'],
        'quantity': ing['quantity'],
        'unit': ing['unit'],
        'alert_threshold': ing['alert_threshold'],
        'created_at': now,
      });
      ingredientIds[ing['name'] as String] = id;
    }

    Future<void> recipe(String pizza, String ingredient, double qty) async {
      await db.insert('recipes', {
        'product_id': productIds[pizza]!,
        'ingredient_id': ingredientIds[ingredient]!,
        'quantity_needed': qty,
      });
    }

    await recipe('Margherita', 'Farine', 0.25);
    await recipe('Margherita', 'Sauce tomate', 0.1);
    await recipe('Margherita', 'Mozzarella', 0.15);
    await recipe('Margherita', 'Basilic', 0.02);

    await recipe('Reine', 'Farine', 0.25);
    await recipe('Reine', 'Sauce tomate', 0.1);
    await recipe('Reine', 'Mozzarella', 0.15);
    await recipe('Reine', 'Jambon', 0.1);
    await recipe('Reine', 'Champignons', 0.08);

    await recipe('4 Fromages', 'Farine', 0.25);
    await recipe('4 Fromages', 'Fromages mixtes', 0.25);
    await recipe('4 Fromages', 'Mozzarella', 0.1);

    await recipe('Pepperoni', 'Farine', 0.25);
    await recipe('Pepperoni', 'Sauce tomate', 0.1);
    await recipe('Pepperoni', 'Mozzarella', 0.15);
    await recipe('Pepperoni', 'Pepperoni', 0.12);

    await recipe('Végétarienne', 'Farine', 0.25);
    await recipe('Végétarienne', 'Sauce tomate', 0.1);
    await recipe('Végétarienne', 'Mozzarella', 0.12);
    await recipe('Végétarienne', 'Légumes mixtes', 0.2);

    await recipe('Poulet', 'Farine', 0.25);
    await recipe('Poulet', 'Sauce tomate', 0.1);
    await recipe('Poulet', 'Mozzarella', 0.15);
    await recipe('Poulet', 'Poulet', 0.15);

    await recipe('BBQ Chicken', 'Farine', 0.25);
    await recipe('BBQ Chicken', 'Mozzarella', 0.15);
    await recipe('BBQ Chicken', 'Poulet', 0.18);

    await db.insert('customers', {
      'restaurant_id': restaurantId,
      'name': 'Jean Mukendi',
      'phone': '+243 810 111 222',
      'address': 'Gombe, Kinshasa',
      'notes': 'Client démo',
      'created_at': now,
      'updated_at': now,
    });
    await db.insert('customers', {
      'restaurant_id': restaurantId,
      'name': 'Marie Kabongo',
      'phone': '+243 820 333 444',
      'address': 'Limete, Kinshasa',
      'notes': 'Client démo',
      'created_at': now,
      'updated_at': now,
    });
  }
}

class _PizzaSeed {
  final String name;
  final String category;
  final String description;
  final String ingredients;
  final List<int> prices;

  _PizzaSeed(
    this.name,
    this.category,
    this.description,
    this.ingredients,
    this.prices,
  );
}

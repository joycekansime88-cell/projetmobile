class AppConstants {
  static const String appName = 'Pizzeria POS';
  static const String defaultPizzeriaName = 'Pizza House Kinshasa';
  static const String currency = 'FC';
  static const int defaultDeliveryFee = 2000;
  static const String dbName = 'pizzeria_pos.db';
  static const int dbVersion = 3;
}

class OrderStatus {
  static const String pending = 'en_attente';
  static const String confirmed = 'confirmee';
  static const String preparing = 'en_preparation';
  static const String ready = 'prete';
  static const String delivering = 'en_livraison';
  static const String completed = 'livree';
  static const String delivered = completed;
  static const String cancelled = 'annulee';

  static const List<String> all = [
    pending,
    confirmed,
    preparing,
    ready,
    delivering,
    completed,
    cancelled,
  ];

  static String label(String status) {
    switch (status) {
      case pending:
        return 'En attente';
      case confirmed:
        return 'Confirmée';
      case preparing:
        return 'En préparation';
      case ready:
        return 'Prête';
      case delivering:
        return 'En livraison';
      case completed:
        return 'Livrée';
      case cancelled:
        return 'Annulée';
      default:
        return status;
    }
  }
}

class ConsumptionMode {
  static const String dineIn = 'sur_place';
  static const String takeaway = 'a_emporter';
  static const String delivery = 'livraison';

  static String label(String mode) {
    switch (mode) {
      case dineIn:
        return 'Sur place';
      case takeaway:
        return 'À emporter';
      case delivery:
        return 'Livraison';
      default:
        return mode;
    }
  }
}

class PaymentMethod {
  static const String cash = 'especes';
  static const String mobileMoney = 'mobile_money';
  static const String card = 'carte';

  static String label(String method) {
    switch (method) {
      case cash:
        return 'Espèces';
      case mobileMoney:
        return 'Mobile Money';
      case card:
        return 'Carte';
      default:
        return method;
    }
  }
}

class PaymentStatus {
  static const String pending = 'en_attente';
  static const String partial = 'partiel';
  static const String paid = 'paye';

  static String label(String status) {
    switch (status) {
      case pending:
        return 'En attente';
      case partial:
        return 'Partiel';
      case paid:
        return 'Payé';
      default:
        return status;
    }
  }
}

class ProductSize {
  static const String small = 'petite';
  static const String medium = 'moyenne';
  static const String large = 'grande';

  static String label(String size) {
    switch (size) {
      case small:
        return 'Petite';
      case medium:
        return 'Moyenne';
      case large:
        return 'Grande';
      default:
        return size;
    }
  }
}

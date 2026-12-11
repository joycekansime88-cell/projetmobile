class Ingredient {
  final int? id;
  final String name;
  final double quantity;
  final String unit;
  final double alertThreshold;
  final String createdAt;

  const Ingredient({
    this.id,
    required this.name,
    required this.quantity,
    required this.unit,
    required this.alertThreshold,
    required this.createdAt,
  });

  bool get isLow => quantity <= alertThreshold;

  Ingredient copyWith({
    int? id,
    String? name,
    double? quantity,
    String? unit,
    double? alertThreshold,
    String? createdAt,
  }) {
    return Ingredient(
      id: id ?? this.id,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      alertThreshold: alertThreshold ?? this.alertThreshold,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory Ingredient.fromMap(Map<String, dynamic> map) => Ingredient(
        id: map['id'] as int?,
        name: map['name'] as String,
        quantity: (map['quantity'] as num).toDouble(),
        unit: map['unit'] as String,
        alertThreshold: (map['alert_threshold'] as num).toDouble(),
        createdAt: map['created_at'] as String,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'quantity': quantity,
        'unit': unit,
        'alert_threshold': alertThreshold,
        'created_at': createdAt,
      };
}

class StockMovement {
  final int? id;
  final int ingredientId;
  final String type; // entree | sortie
  final double quantity;
  final String? reason;
  final int? orderId;
  final String createdAt;
  final String? ingredientName;

  const StockMovement({
    this.id,
    required this.ingredientId,
    required this.type,
    required this.quantity,
    this.reason,
    this.orderId,
    required this.createdAt,
    this.ingredientName,
  });

  factory StockMovement.fromMap(Map<String, dynamic> map) => StockMovement(
        id: map['id'] as int?,
        ingredientId: map['ingredient_id'] as int,
        type: map['type'] as String,
        quantity: (map['quantity'] as num).toDouble(),
        reason: map['reason'] as String?,
        orderId: map['order_id'] as int?,
        createdAt: map['created_at'] as String,
        ingredientName: map['ingredient_name'] as String?,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'ingredient_id': ingredientId,
        'type': type,
        'quantity': quantity,
        'reason': reason,
        'order_id': orderId,
        'created_at': createdAt,
      };
}

class RecipeLine {
  final int? id;
  final int productId;
  final int ingredientId;
  final double quantityNeeded;
  final String? ingredientName;
  final String? unit;

  const RecipeLine({
    this.id,
    required this.productId,
    required this.ingredientId,
    required this.quantityNeeded,
    this.ingredientName,
    this.unit,
  });

  factory RecipeLine.fromMap(Map<String, dynamic> map) => RecipeLine(
        id: map['id'] as int?,
        productId: map['product_id'] as int,
        ingredientId: map['ingredient_id'] as int,
        quantityNeeded: (map['quantity_needed'] as num).toDouble(),
        ingredientName: map['ingredient_name'] as String?,
        unit: map['unit'] as String?,
      );
}

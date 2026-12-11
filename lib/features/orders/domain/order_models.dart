import '../../auth/domain/auth_models.dart';

class OrderItem {
  final int? id;
  final int? orderId;
  final int? productId;
  final String productName;
  final String size;
  final int unitPrice;
  final int quantity;
  final String? extras;
  final String? notes;
  final int lineTotal;

  const OrderItem({
    this.id,
    this.orderId,
    this.productId,
    required this.productName,
    required this.size,
    required this.unitPrice,
    required this.quantity,
    this.extras,
    this.notes,
    required this.lineTotal,
  });

  factory OrderItem.fromMap(Map<String, dynamic> map) => OrderItem(
    id: map['id'] as int?,
    orderId: map['order_id'] as int?,
    productId: map['product_id'] as int?,
    productName: map['product_name'] as String,
    size: map['size'] as String,
    unitPrice: map['unit_price'] as int,
    quantity: map['quantity'] as int,
    extras: map['extras'] as String?,
    notes: map['notes'] as String?,
    lineTotal: map['line_total'] as int,
  );

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    if (orderId != null) 'order_id': orderId,
    'product_id': productId,
    'product_name': productName,
    'size': size,
    'unit_price': unitPrice,
    'quantity': quantity,
    'extras': extras,
    'notes': notes,
    'line_total': lineTotal,
  };
}

class Order {
  final int? id;
  final String orderNumber;
  final int? customerId;
  final String? customerName;
  final String? customerPhone;
  final String consumptionMode;
  final String status;
  final int subtotal;
  final int discount;
  final int deliveryFee;
  final int total;
  final int paidAmount;
  final String? notes;
  final String createdAt;
  final String updatedAt;
  final List<OrderItem> items;

  const Order({
    this.id,
    required this.orderNumber,
    this.customerId,
    this.customerName,
    this.customerPhone,
    required this.consumptionMode,
    required this.status,
    this.subtotal = 0,
    this.discount = 0,
    this.deliveryFee = 0,
    this.total = 0,
    this.paidAmount = 0,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
    this.items = const [],
  });

  int get remaining => (total - paidAmount).clamp(0, total);

  Order copyWith({
    int? id,
    String? orderNumber,
    int? customerId,
    String? customerName,
    String? customerPhone,
    String? consumptionMode,
    String? status,
    int? subtotal,
    int? discount,
    int? deliveryFee,
    int? total,
    int? paidAmount,
    String? notes,
    String? createdAt,
    String? updatedAt,
    List<OrderItem>? items,
  }) {
    return Order(
      id: id ?? this.id,
      orderNumber: orderNumber ?? this.orderNumber,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      consumptionMode: consumptionMode ?? this.consumptionMode,
      status: status ?? this.status,
      subtotal: subtotal ?? this.subtotal,
      discount: discount ?? this.discount,
      deliveryFee: deliveryFee ?? this.deliveryFee,
      total: total ?? this.total,
      paidAmount: paidAmount ?? this.paidAmount,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      items: items ?? this.items,
    );
  }

  factory Order.fromMap(Map<String, dynamic> map, {List<OrderItem>? items}) {
    return Order(
      id: map['id'] as int?,
      orderNumber: map['order_number'] as String,
      customerId: map['customer_id'] as int?,
      customerName: map['customer_name'] as String?,
      customerPhone: map['customer_phone'] as String?,
      consumptionMode: map['consumption_mode'] as String,
      status: map['status'] as String,
      subtotal: map['subtotal'] as int? ?? 0,
      discount: map['discount'] as int? ?? 0,
      deliveryFee: map['delivery_fee'] as int? ?? 0,
      total: map['total'] as int? ?? 0,
      paidAmount: map['paid_amount'] as int? ?? 0,
      notes: map['notes'] as String?,
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String,
      items: items ?? const [],
    );
  }

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'restaurant_id': TenantContext.restaurantId,
    'customer_user_id': TenantContext.currentUser?.userRole == UserRole.client
        ? TenantContext.currentUser?.id
        : null,
    'order_number': orderNumber,
    'customer_id': customerId,
    'customer_name': customerName,
    'customer_phone': customerPhone,
    'consumption_mode': consumptionMode,
    'status': status,
    'subtotal': subtotal,
    'discount': discount,
    'delivery_fee': deliveryFee,
    'total': total,
    'paid_amount': paidAmount,
    'notes': notes,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };
}

/// Ligne panier temporaire avant enregistrement.
class CartLine {
  final int productId;
  final String productName;
  final String size;
  final int unitPrice;
  final int quantity;
  final String? extras;
  final int extraPrice;
  final List<int> extraIds;
  final String? notes;

  const CartLine({
    required this.productId,
    required this.productName,
    required this.size,
    required this.unitPrice,
    required this.quantity,
    this.extras,
    this.extraPrice = 0,
    this.extraIds = const [],
    this.notes,
  });

  int get lineTotal => (unitPrice + extraPrice) * quantity;

  CartLine copyWith({
    int? productId,
    String? productName,
    String? size,
    int? unitPrice,
    int? quantity,
    String? extras,
    int? extraPrice,
    List<int>? extraIds,
    String? notes,
  }) {
    return CartLine(
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      size: size ?? this.size,
      unitPrice: unitPrice ?? this.unitPrice,
      quantity: quantity ?? this.quantity,
      extras: extras ?? this.extras,
      extraPrice: extraPrice ?? this.extraPrice,
      extraIds: extraIds ?? this.extraIds,
      notes: notes ?? this.notes,
    );
  }

  OrderItem toOrderItem() => OrderItem(
    productId: productId,
    productName: productName,
    size: size,
    unitPrice: unitPrice + extraPrice,
    quantity: quantity,
    extras: extras,
    notes: notes,
    lineTotal: lineTotal,
  );
}

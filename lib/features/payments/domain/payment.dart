class Payment {
  final int? id;
  final int orderId;
  final int amount;
  final String method;
  final String status;
  final String? notes;
  final String createdAt;

  const Payment({
    this.id,
    required this.orderId,
    required this.amount,
    required this.method,
    required this.status,
    this.notes,
    required this.createdAt,
  });

  factory Payment.fromMap(Map<String, dynamic> map) => Payment(
        id: map['id'] as int?,
        orderId: map['order_id'] as int,
        amount: map['amount'] as int,
        method: map['method'] as String,
        status: map['status'] as String,
        notes: map['notes'] as String?,
        createdAt: map['created_at'] as String,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'order_id': orderId,
        'amount': amount,
        'method': method,
        'status': status,
        'notes': notes,
        'created_at': createdAt,
      };
}

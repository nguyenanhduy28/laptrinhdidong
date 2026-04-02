class Order {
  final int? id;
  final int userId;
  final int? shipperId;      // Có thể null nếu chưa có shipper nhận
  final double totalAmount;
  final String status;       // 'pending', 'shipping', 'completed', 'cancelled'
  final String paymentMethod; // 'COD', 'Online'
  final String address;
  final DateTime? createdAt;

  Order({
    this.id,
    required this.userId,
    this.shipperId,
    required this.totalAmount,
    required this.status,
    required this.paymentMethod,
    required this.address,
    this.createdAt,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      id: json['id'],
      userId: json['user_id'],
      shipperId: json['shipper_id'],
      totalAmount: (json['total_amount'] as num?)?.toDouble() ?? 0.0,
      status: json['status'] ?? 'pending',
      paymentMethod: json['payment_method'] ?? 'COD',
      address: json['address'] ?? '',
      // Xử lý ngày tháng
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'shipper_id': shipperId,
      'total_amount': totalAmount,
      'status': status,
      'payment_method': paymentMethod,
      'address': address,
      'created_at': createdAt?.toIso8601String(),
    };
  }
}
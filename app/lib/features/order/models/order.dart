class OrderItem {
  const OrderItem({
    required this.foodId,
    required this.foodName,
    required this.unitPrice,
    required this.quantity,
    required this.total,
  });

  final String foodId;
  final String foodName;
  final double unitPrice;
  final int quantity;
  final double total;

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      foodId: json['foodId'] as String? ?? '',
      foodName: json['foodName'] as String? ?? '',
      unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? 0,
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      total: (json['total'] as num?)?.toDouble() ?? 0,
    );
  }
}

class Order {
  const Order({
    required this.id,
    required this.orderNumber,
    required this.status,
    required this.totalAmount,
    required this.ticketId,
    required this.pnrNumber,
    required this.passengerName,
    required this.createdAt,
    required this.updatedAt,
    required this.items,
    this.deliveryAddress,
    this.notes,
    this.deliveryPersonName,
  });

  final String id;
  final String orderNumber;
  final String status;
  final double totalAmount;
  final String? deliveryAddress;
  final String? notes;
  final String ticketId;
  final String pnrNumber;
  final String passengerName;
  final String? deliveryPersonName;
  final String createdAt;
  final String updatedAt;
  final List<OrderItem> items;

  factory Order.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>? ?? const <dynamic>[];
    return Order(
      id: json['id'] as String? ?? '',
      orderNumber: json['orderNumber'] as String? ?? '',
      status: json['status'] as String? ?? '',
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0,
      deliveryAddress: json['deliveryAddress'] as String?,
      notes: json['notes'] as String?,
      ticketId: json['ticketId'] as String? ?? '',
      pnrNumber: json['pnrNumber'] as String? ?? '',
      passengerName: json['passengerName'] as String? ?? '',
      deliveryPersonName: json['deliveryPersonName'] as String?,
      createdAt: json['createdAt'] as String? ?? '',
      updatedAt: json['updatedAt'] as String? ?? '',
      items: rawItems
          .map((item) => OrderItem.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  bool get isPending => status == 'Pending';
  bool get isApproved => status == 'Approved';

  /// Đơn đã kết thúc, không cần polling nữa.
  bool get isFinished =>
      status == 'Delivered' || status == 'Rejected' || status == 'Cancelled';

  String get statusLabel {
    switch (status) {
      case 'Pending':
        return 'Chờ nhà hàng duyệt';
      case 'Approved':
        return 'Đã duyệt';
      case 'Rejected':
        return 'Bị từ chối';
      case 'Preparing':
        return 'Đang chuẩn bị';
      case 'OutForDelivery':
        return 'Đang giao';
      case 'Delivered':
        return 'Đã giao';
      case 'Cancelled':
        return 'Đã hủy';
      default:
        return status;
    }
  }

  String get totalLabel => '${totalAmount.toStringAsFixed(0)} đ';
}
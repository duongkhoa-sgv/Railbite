class Delivery {
  const Delivery({
    required this.id,
    required this.orderId,
    required this.status,
    this.orderNumber = '',
    this.deliveryPersonId,
    this.deliveryPersonName,
    this.assignedAt,
    this.pickedUpAt,
    this.deliveredAt,
  });

  final String id;
  final String orderId;
  final String orderNumber;
  final String status;
  final String? deliveryPersonId;
  final String? deliveryPersonName;
  final DateTime? assignedAt;
  final DateTime? pickedUpAt;
  final DateTime? deliveredAt;

  DateTime? get updatedAt => deliveredAt ?? pickedUpAt ?? assignedAt;

  String get statusLabel => switch (status) {
        'Pending' => 'Chờ xác nhận',
        'Approved' => 'Đã xác nhận',
        'Preparing' => 'Đang chuẩn bị',
        'OutForDelivery' => 'Đang giao hàng',
        'Delivered' => 'Giao hàng thành công',
        'DeliveryFailed' => 'Giao thất bại',
        'Rejected' => 'Từ chối',
        'Cancelled' => 'Đã hủy',
        _ => status,
      };

  static DateTime? _parseDate(Object? raw) {
    if (raw is DateTime) return raw;
    if (raw is String && raw.isNotEmpty) return DateTime.tryParse(raw);
    return null;
  }

  factory Delivery.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['orderStatus'] ??
        json['OrderStatus'] ??
        json['status'] ??
        json['Status'] ??
        '';

    return Delivery(
      id: (json['id'] ?? json['Id'] ?? '').toString(),
      orderId: (json['orderId'] ?? json['OrderId'] ?? '').toString(),
      orderNumber: (json['orderNumber'] ?? json['OrderNumber'] ?? '').toString(),
      status: rawStatus.toString(),
      deliveryPersonId:
          (json['deliveryPersonId'] ?? json['DeliveryPersonId'])?.toString(),
      deliveryPersonName:
          (json['deliveryPersonName'] ?? json['DeliveryPersonName'])?.toString(),
      assignedAt: _parseDate(json['assignedAt'] ?? json['AssignedAt']),
      pickedUpAt: _parseDate(json['pickedUpAt'] ?? json['PickedUpAt']),
      deliveredAt: _parseDate(json['deliveredAt'] ?? json['DeliveredAt']),
    );
  }
}
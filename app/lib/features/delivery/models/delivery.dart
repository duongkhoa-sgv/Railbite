class Delivery {
  const Delivery({
    required this.id,
    required this.orderId,
    required this.status,
    this.deliveryPersonId,
    this.deliveryPersonName,
    this.updatedAt,
  });

  final String id;
  final String orderId;
  final String status; // VD: Assigned, PickedUp, Delivered
  final String? deliveryPersonId;
  final String? deliveryPersonName;
  final DateTime? updatedAt;

  factory Delivery.fromJson(Map<String, dynamic> json) {
    final rawUpdated = json['updatedAt'] ?? json['UpdatedAt'];
    return Delivery(
      id: (json['id'] ?? json['Id'] ?? '').toString(),
      orderId: (json['orderId'] ?? json['OrderId'] ?? '').toString(),
      status: (json['status'] ?? json['Status'] ?? 'Assigned').toString(),
      deliveryPersonId:
          (json['deliveryPersonId'] ?? json['DeliveryPersonId'])?.toString(),
      deliveryPersonName:
          (json['deliveryPersonName'] ?? json['DeliveryPersonName'])?.toString(),
      updatedAt: rawUpdated is String ? DateTime.tryParse(rawUpdated) : null,
    );
  }
}
import '../../../core/utils/currency.dart';

class OrderItem {
  const OrderItem({
    required this.foodName,
    required this.quantity,
    required this.unitPrice,
  });

  final String foodName;
  final int quantity;
  final num unitPrice;

  factory OrderItem.fromJson(Map<String, dynamic> json) => OrderItem(
        foodName: (json['foodName'] ?? '').toString(),
        quantity: _toInt(json['quantity']),
        unitPrice: (json['unitPrice'] as num?) ?? 0,
      );

  String get label => '$quantity× $foodName';
}

class RestaurantOrder {
  const RestaurantOrder({
    required this.id,
    required this.orderNumber,
    required this.status,
    required this.totalAmount,
    required this.passengerName,
    required this.items,
    this.createdAt,
    this.updatedAt,
    this.notes,
    this.deliveryAddress,
    this.deliveryPersonName,
    this.failedDeliveryAttempts = 0,
  });

  final String id;
  final String orderNumber;
  final String status;
  final String passengerName;
  final num totalAmount;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? notes;
  final String? deliveryAddress;
  final String? deliveryPersonName;
  final int failedDeliveryAttempts;
  final List<OrderItem> items;

  factory RestaurantOrder.fromJson(Map<String, dynamic> json) => RestaurantOrder(
        id: (json['id'] ?? '').toString(),
        orderNumber: (json['orderNumber'] ?? '').toString(),
        status: (json['status'] ?? '').toString(),
        passengerName: (json['passengerName'] ?? '').toString(),
        totalAmount: (json['totalAmount'] as num?) ?? 0,
        createdAt: _parseUtc(json['createdAt']),
        updatedAt: _parseUtc(json['updatedAt']),
        notes: json['notes'] as String?,
        deliveryAddress: json['deliveryAddress'] as String?,
        deliveryPersonName: json['deliveryPersonName'] as String?,
        failedDeliveryAttempts: _toInt(json['failedDeliveryAttempts']),
        items: (json['items'] as List?)
                ?.whereType<Map<String, dynamic>>()
                .map(OrderItem.fromJson)
                .toList() ??
            const <OrderItem>[],
      );

  bool get isDelivered => status == 'Delivered';

  bool get isPending =>
      !const {'Delivered', 'Cancelled', 'Rejected'}.contains(status);

  bool get isCompletedToday {
    if (!(status == 'Delivered' || status == 'Cancelled') || updatedAt == null) {
      return false;
    }
    final now = DateTime.now();
    final date = updatedAt!;
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  String get statusLabel => switch (status) {
        'Pending' => 'Chờ xác nhận',
        'Approved' => 'Đã xác nhận',
        'Rejected' => 'Từ chối',
        'Preparing' => 'Đang chuẩn bị',
        'OutForDelivery' => 'Đang giao hàng',
        'Delivered' => 'Giao hàng thành công',
        'DeliveryFailed' => 'Giao thất bại',
        'Cancelled' => 'Đã hủy',
        _ => status,
      };

  String get totalLabel => formatVnd(totalAmount);
  String get createdLabel => _dtLabel(createdAt);
  String get updatedLabel => _dtLabel(updatedAt);
  String get itemsLabel => items.map((e) => e.label).join(', ');
}

/// API trả giờ UTC không kèm hậu tố "Z" → coi là UTC rồi đổi sang giờ máy.
DateTime? _parseUtc(dynamic value) {
  final raw = value?.toString();
  if (raw == null || raw.isEmpty) return null;
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return null;
  if (parsed.isUtc) return parsed.toLocal();
  return DateTime.utc(
    parsed.year,
    parsed.month,
    parsed.day,
    parsed.hour,
    parsed.minute,
    parsed.second,
  ).toLocal();
}

String _dtLabel(DateTime? dt) {
  if (dt == null) return '--/--/---- --:--';
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(dt.day)}/${two(dt.month)}/${dt.year} '
      '${two(dt.hour)}:${two(dt.minute)}';
}

int _toInt(dynamic value) {
  if (value is int) return value;
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

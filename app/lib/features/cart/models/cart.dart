import '../../../core/utils/currency.dart';

class CartItem {
  const CartItem({
    required this.id,
    required this.foodId,
    required this.name,
    required this.quantity,
    required this.unitPrice,
    required this.total,
    this.imageUrl,
  });

  final String id;
  final String foodId;
  final String name;
  final String? imageUrl;
  final int quantity;
  final num unitPrice;
  final num total;

  factory CartItem.fromJson(Map<String, dynamic> json) => CartItem(
        id: (json['id'] ?? '').toString(),
        foodId: (json['foodId'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        imageUrl: json['imageUrl'] as String?,
        quantity: _toInt(json['quantity']),
        unitPrice: (json['unitPrice'] as num?) ?? 0,
        total: (json['total'] as num?) ?? 0,
      );

  String get unitPriceLabel => formatVnd(unitPrice);
  String get totalLabel => formatVnd(total);
}

class Cart {
  const Cart({required this.id, required this.items, required this.total});

  final String id;
  final List<CartItem> items;
  final num total;

  factory Cart.fromJson(Map<String, dynamic> json) => Cart(
        id: (json['id'] ?? '').toString(),
        items: (json['items'] as List?)
                ?.whereType<Map<String, dynamic>>()
                .map(CartItem.fromJson)
                .toList() ??
            const <CartItem>[],
        total: (json['total'] as num?) ?? 0,
      );

  String get totalLabel => formatVnd(total);
  int get count => items.fold(0, (sum, item) => sum + item.quantity);
}

class PlacedOrderItem {
  const PlacedOrderItem({
    required this.foodId,
    required this.foodName,
    required this.quantity,
    required this.unitPrice,
  });

  final String foodId;
  final String foodName;
  final int quantity;
  final num unitPrice;

  factory PlacedOrderItem.fromJson(Map<String, dynamic> json) => PlacedOrderItem(
        foodId: (json['foodId'] ?? '').toString(),
        foodName: (json['foodName'] ?? '').toString(),
        quantity: _toInt(json['quantity']),
        unitPrice: (json['unitPrice'] as num?) ?? 0,
      );

  String get label => '$quantity× $foodName';
}

class PlacedOrder {
  const PlacedOrder({
    required this.id,
    required this.stationName,
    required this.status,
    required this.totalAmount,
    required this.items,
    this.createdAt,
    this.failedDeliveryAttempts = 0,
  });

  final String id;
  final String stationName;
  final String status;
  final num totalAmount;
  final DateTime? createdAt;
  final int failedDeliveryAttempts;
  final List<PlacedOrderItem> items;

  factory PlacedOrder.fromJson(Map<String, dynamic> json) => PlacedOrder(
        id: (json['id'] ?? '').toString(),
        stationName: (json['stationName'] ?? '').toString(),
        status: (json['status'] ?? '').toString(),
        totalAmount: (json['totalAmount'] as num?) ?? 0,
        createdAt: _parseUtc(json['createdAt']),
        failedDeliveryAttempts: _toInt(json['failedDeliveryAttempts']),
        items: (json['items'] as List?)
                ?.whereType<Map<String, dynamic>>()
                .map(PlacedOrderItem.fromJson)
                .toList() ??
            const <PlacedOrderItem>[],
      );

  String get totalLabel => formatVnd(totalAmount);
  String get createdLabel => _dtLabel(createdAt);
  String get itemsLabel => items.map((e) => e.label).join(', ');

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
}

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

String money(num value) => '${value.toStringAsFixed(value % 1 == 0 ? 0 : 2)} đ';

class CartItem {
  CartItem.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String, name = j['name'] as String,
        quantity = j['quantity'] as int, unitPrice = j['unitPrice'] as num,
        total = j['total'] as num;
  final String id, name;
  final int quantity;
  final num unitPrice, total;
}
class Cart {
  Cart.fromJson(Map<String, dynamic> j)
      : items = (j['items'] as List).map((e) => CartItem.fromJson(e as Map<String, dynamic>)).toList(),
        total = j['total'] as num;
  final List<CartItem> items;
  final num total;
}
class WalletTransaction {
  WalletTransaction.fromJson(Map<String, dynamic> j)
      : amount = j['amount'] as num, type = j['type'] as String,
        description = j['description'] as String?, createdAt = DateTime.parse(j['createdAt'] as String);
  final num amount;
  final String type;
  final String? description;
  final DateTime createdAt;
}

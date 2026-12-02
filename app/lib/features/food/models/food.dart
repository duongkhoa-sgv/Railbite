import '../../../core/utils/currency.dart';

class FoodCategory {
  const FoodCategory({required this.id, required this.name});
  final String id;
  final String name;
  factory FoodCategory.fromJson(Map<String, dynamic> json) => FoodCategory(
    id: json['id'] as String, name: json['name'] as String,
  );
}

class Food {
  const Food({required this.id, required this.categoryId, required this.name,
    required this.price, required this.preparationTimeMinutes,
    required this.isAvailable, this.restaurantId, this.description, this.imageUrl});
  final String id, categoryId, name;
  final String? restaurantId, description, imageUrl;
  final num price;
  final int preparationTimeMinutes;
  final bool isAvailable;
  factory Food.fromJson(Map<String, dynamic> json) => Food(
    id: json['id'] as String, categoryId: json['categoryId'] as String,
    name: json['name'] as String, price: json['price'] as num,
    preparationTimeMinutes: (json['preparationTimeMinutes'] as num).toInt(),
    isAvailable: json['isAvailable'] as bool,
    restaurantId: json['restaurantId'] as String?,
    description: json['description'] as String?, imageUrl: json['imageUrl'] as String?,
  );
  String get priceLabel => formatVnd(price);
}

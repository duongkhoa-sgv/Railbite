import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../models/cart.dart';

class CartApi {
  CartApi({Dio? dio}) : _dio = dio ?? ApiClient.dio;

  final Dio _dio;

  static const String _basePath = '/cart';

  Future<Cart> getCart() async {
    final response = await _dio.get<Map<String, dynamic>>(_basePath);
    return Cart.fromJson(response.data ?? const <String, dynamic>{});
  }

  Future<Cart> addItem({required String foodId, int quantity = 1}) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '$_basePath/items',
      data: {'foodId': foodId, 'quantity': quantity},
    );
    return Cart.fromJson(response.data ?? const <String, dynamic>{});
  }

  Future<Cart> updateItem({
    required String itemId,
    required int quantity,
  }) async {
    final response = await _dio.put<Map<String, dynamic>>(
      '$_basePath/items/$itemId',
      data: {'quantity': quantity},
    );
    return Cart.fromJson(response.data ?? const <String, dynamic>{});
  }

  Future<Cart> removeItem(String itemId) async {
    final response = await _dio.delete<Map<String, dynamic>>(
      '$_basePath/items/$itemId',
    );
    return Cart.fromJson(response.data ?? const <String, dynamic>{});
  }

  Future<Cart> clear() async {
    final response = await _dio.delete<Map<String, dynamic>>(
      '$_basePath/items',
    );
    return Cart.fromJson(response.data ?? const <String, dynamic>{});
  }

  Future<PlacedOrder> checkout({required String stationName}) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '$_basePath/checkout',
      data: {'stationName': stationName},
    );
    return PlacedOrder.fromJson(response.data ?? const <String, dynamic>{});
  }

  Future<List<PlacedOrder>> getPlacedOrders() async {
    final response = await _dio.get<List<dynamic>>('$_basePath/placed-orders');
    return (response.data ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(PlacedOrder.fromJson)
        .toList();
  }

  Future<PlacedOrder> cancelPlacedOrder(String orderId) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '$_basePath/placed-orders/$orderId/cancel',
    );
    return PlacedOrder.fromJson(response.data ?? const <String, dynamic>{});
  }
}

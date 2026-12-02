import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../models/restaurant_order.dart';

class OrdersApi {
  OrdersApi({Dio? dio}) : _dio = dio ?? ApiClient.dio;

  final Dio _dio;

  static const String _basePath = '/restaurant/orders';

  Future<List<RestaurantOrder>> getAll() async {
    final response = await _dio.get<List<dynamic>>(_basePath);
    return (response.data ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(RestaurantOrder.fromJson)
        .toList();
  }

  Future<void> confirmOrder(String id) async {
    await _dio.post<Map<String, dynamic>>('$_basePath/$id/confirm');
  }
}

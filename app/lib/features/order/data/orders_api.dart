import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../models/order.dart';

String formatOrderApiError(Object error) {
  if (error is DioException) {
    final data = error.response?.data;
    if (data is Map<String, dynamic>) {
      final msg = data['detail'] ?? data['message'] ?? data['title'];
      if (msg != null && msg.toString().isNotEmpty) {
        return msg.toString();
      }
    }
    if (error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout) {
      return 'Không kết nối được server. Kiểm tra API đang chạy.';
    }
    if (error.message != null && error.message!.isNotEmpty) {
      return error.message!;
    }
  }
  return error.toString();
}

class OrdersApi {
  OrdersApi({Dio? dio}) : _dio = dio ?? ApiClient.dio;

  final Dio _dio;

  List<Order> _parseList(List<dynamic>? data) {
    return (data ?? const <dynamic>[])
        .map((item) => Order.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Order> create({
    required String ticketId,
    required String stopId,
    String? notes,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/orders',
      data: {'ticketId': ticketId, 'stopId': stopId, 'notes': notes},
    );
    return Order.fromJson(response.data ?? const <String, dynamic>{});
  }

  Future<List<Order>> getMyOrders() async {
    final response = await _dio.get<List<dynamic>>('/orders');
    return _parseList(response.data);
  }

  Future<Order> getMyOrder(String id) async {
    final response = await _dio.get<Map<String, dynamic>>('/orders/$id');
    return Order.fromJson(response.data ?? const <String, dynamic>{});
  }

  Future<Order> cancel(String id) async {
    final response = await _dio.post<Map<String, dynamic>>('/orders/$id/cancel');
    return Order.fromJson(response.data ?? const <String, dynamic>{});
  }

  Future<List<Order>> getRestaurantOrders() async {
    final response = await _dio.get<List<dynamic>>('/restaurant/orders');
    return _parseList(response.data);
  }

  Future<Order> approve(String id) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/restaurant/orders/$id/approve',
    );
    return Order.fromJson(response.data ?? const <String, dynamic>{});
  }

  Future<Order> reject(String id) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/restaurant/orders/$id/reject',
    );
    return Order.fromJson(response.data ?? const <String, dynamic>{});
  }
}
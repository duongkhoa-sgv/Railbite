import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../models/delivery.dart';

class DeliveriesApi {
  DeliveriesApi({Dio? dio}) : _dio = dio ?? ApiClient.dio;

  final Dio _dio;

  Future<List<Delivery>> getMyDeliveries() async {
    final response = await _dio.get<List<dynamic>>('/deliveries/my');
    return (response.data ?? const <dynamic>[])
        .whereType>()
        .map(Delivery.fromJson)
        .toList();
  }

  Future<Delivery?> getByOrderId(String orderId) async {
    final response = await _dio.get>(
      '/deliveries/by-order/$orderId',
    );
    final data = response.data;
    if (data == null || data.isEmpty) {
      return null;
    }
    return Delivery.fromJson(data);
  }

  Future<Delivery> assign({
    required String orderId,
    required String deliveryPersonId,
  }) async {
    final response = await _dio.post>(
      '/deliveries/assign',
      data: {
        'orderId': orderId,
        'deliveryPersonId': deliveryPersonId,
      },
    );
    return Delivery.fromJson(response.data ?? const <String, dynamic>{});
  }

  Future<Delivery> updateStatus({
    required String deliveryId,
    required String status,
  }) async {
    final response = await _dio.patch>(
      '/deliveries/$deliveryId/status',
      data: {'status': status},
    );
    return Delivery.fromJson(response.data ?? const <String, dynamic>{});
  }
}
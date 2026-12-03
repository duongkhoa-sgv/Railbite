import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../models/delivery.dart';

String formatDeliveryApiError(Object error) {
  if (error is DioException) {
    final data = error.response?.data;
    if (data is Map<String, dynamic>) {
      final msg = data['message'] ?? data['title'] ?? data['detail'];
      if (msg != null && msg.toString().isNotEmpty) {
        return msg.toString();
      }
    }
    if (error.message != null && error.message!.isNotEmpty) {
      return error.message!;
    }
  }
  return error.toString();
}

class DeliveriesApi {
  DeliveriesApi({Dio? dio}) : _dio = dio ?? ApiClient.dio;

  final Dio _dio;

  static const String _basePath = '/deliveries';

  Future<List<Delivery>> getMyDeliveries() async {
    final response = await _dio.get<List<dynamic>>('$_basePath/my');
    return (response.data ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(Delivery.fromJson)
        .toList();
  }

  Future<Delivery?> getByOrderId(String orderId) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '$_basePath/by-order/$orderId',
      );
      final data = response.data;
      if (data == null || data.isEmpty) {
        return null;
      }
      return Delivery.fromJson(data);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        return null;
      }
      rethrow;
    }
  }

  Future<Delivery> assign({
    required String orderId,
    required String deliveryPersonId,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '$_basePath/assign',
      data: {
        'orderId': orderId,
        'deliveryPersonId': deliveryPersonId,
      },
    );
    return Delivery.fromJson(response.data ?? const <String, dynamic>{});
  }

  Future<Delivery> updateStatus({
    required String deliveryId,
    required Object status,
  }) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '$_basePath/$deliveryId/status',
      data: {'status': status},
    );
    return Delivery.fromJson(response.data ?? const <String, dynamic>{});
  }
}
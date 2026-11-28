import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../models/delivery_person.dart';

class DeliveryPersonsApi {
  DeliveryPersonsApi({Dio? dio}) : _dio = dio ?? ApiClient.dio;

  final Dio _dio;

  Future<List<DeliveryPerson>> getAll() async {
    final response = await _dio.get<List<dynamic>>(
      '/restaurant/delivery-persons',
    );
    return (response.data ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(DeliveryPerson.fromJson)
        .toList();
  }

  Future<DeliveryPerson> create({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/restaurant/delivery-persons',
      data: {
        'name': name,
        'email': email,
        'phone': phone,
        'password': password,
      },
    );
    return DeliveryPerson.fromJson(
      response.data ?? const <String, dynamic>{},
    );
  }

  Future<DeliveryPerson> update({
    required String id,
    required String name,
    required String email,
    required String phone,
  }) async {
    final response = await _dio.put<Map<String, dynamic>>(
      '/restaurant/delivery-persons/$id',
      data: {'name': name, 'email': email, 'phone': phone},
    );
    return DeliveryPerson.fromJson(
      response.data ?? const <String, dynamic>{},
    );
  }

  Future<void> resetPassword({
    required String id,
    required String newPassword,
  }) async {
    await _dio.post<void>(
      '/restaurant/delivery-persons/$id/reset-password',
      data: {'newPassword': newPassword},
    );
  }

  Future<void> setActive({required String id, required bool isActive}) async {
    final action = isActive ? 'activate' : 'deactivate';
    await _dio.post<void>('/restaurant/delivery-persons/$id/$action');
  }
}

String deliveryApiError(Object error) {
  if (error is DioException) {
    final data = error.response?.data;
    if (data is Map<String, dynamic>) {
      final detail = data['detail'];
      if (detail is String && detail.isNotEmpty) {
        return detail;
      }
      final title = data['title'];
      if (title is String && title.isNotEmpty) {
        return title;
      }
    }

    if (error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout) {
      return 'Không kết nối được server. Kiểm tra API đang chạy.';
    }

    return error.message ?? 'Đã có lỗi xảy ra.';
  }

  return error.toString();
}

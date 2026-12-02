import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/network/api_client.dart';
import '../../food/models/food.dart';

String restaurantFoodApiError(Object error) {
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

class RestaurantFoodsApi {
  RestaurantFoodsApi({Dio? dio}) : _dio = dio ?? ApiClient.dio;

  final Dio _dio;

  static const String _basePath = '/restaurant/foods';

  Future<List<Food>> getAll() async {
    final response = await _dio.get<List<dynamic>>(_basePath);
    return (response.data ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(Food.fromJson)
        .toList();
  }

  Future<Food> create({
    required String categoryId,
    required String name,
    required num price,
    String? description,
    String? imageUrl,
    required int preparationTimeMinutes,
    required bool isAvailable,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      _basePath,
      data: {
        'categoryId': categoryId,
        'name': name,
        'description': description,
        'price': price,
        'imageUrl': imageUrl,
        'preparationTimeMinutes': preparationTimeMinutes,
        'isAvailable': isAvailable,
      },
    );
    return Food.fromJson(response.data ?? const <String, dynamic>{});
  }

  Future<Food> update({
    required String id,
    required String categoryId,
    required String name,
    required num price,
    String? description,
    String? imageUrl,
    required int preparationTimeMinutes,
    required bool isAvailable,
  }) async {
    final response = await _dio.put<Map<String, dynamic>>(
      '$_basePath/$id',
      data: {
        'categoryId': categoryId,
        'name': name,
        'description': description,
        'price': price,
        'imageUrl': imageUrl,
        'preparationTimeMinutes': preparationTimeMinutes,
        'isAvailable': isAvailable,
      },
    );
    return Food.fromJson(response.data ?? const <String, dynamic>{});
  }

  Future<void> setAvailable({
    required String id,
    required bool available,
  }) async {
    await _dio.post<Object?>('$_basePath/$id/${available ? 'activate' : 'deactivate'}');
  }

  Future<void> remove({required String id}) async {
    await _dio.delete<Object?>('$_basePath/$id');
  }

  Future<String> uploadImage(XFile file) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '$_basePath/upload-image',
      data: FormData.fromMap({
        'file': await MultipartFile.fromFile(file.path, filename: file.name),
      }),
    );
    return (response.data?['url'] ?? '').toString();
  }
}

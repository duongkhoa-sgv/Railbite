import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';
import '../models/food.dart';

class FoodsApi {
  FoodsApi({Dio? dio}) : _dio = dio ?? ApiClient.dio;
  final Dio _dio;
  Future<List<FoodCategory>> getCategories() async {
    final response = await _dio.get<List<dynamic>>('/categories');
    return (response.data ?? []).map((e) => FoodCategory.fromJson(e as Map<String, dynamic>)).toList();
  }
  Future<List<Food>> getFoods({String? categoryId, String? search}) async {
    final response = await _dio.get<List<dynamic>>('/foods', queryParameters: {
      if (categoryId != null) 'categoryId': categoryId,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
    });
    return (response.data ?? []).map((e) => Food.fromJson(e as Map<String, dynamic>)).toList();
  }
  Future<Food> getFood(String id) async {
    final response = await _dio.get<Map<String, dynamic>>('/foods/$id');
    return Food.fromJson(response.data!);
  }
}

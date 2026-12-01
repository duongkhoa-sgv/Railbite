import 'package:dio/dio.dart';
import '../models/admin_models.dart';

class AdminApi {
  final Dio _dio;

  AdminApi(this._dio);

  // Lưu ý: đối chiếu lại route thực tế ở backend (PR #8 / feat/admin-crud) khi dò toàn bộ P4
  Future<List<TrainModel>> getTrains() async {
    final res = await _dio.get('/trains');
    final list = _extractList(res.data);
    return list
        .map((e) => TrainModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> createTrain(TrainModel model) async {
    await _dio.post('/trains', data: model.toJson());
  }

  Future<void> updateTrain(TrainModel model) async {
    await _dio.put('/trains/${model.id}', data: model.toJson());
  }

  Future<void> deleteTrain(int id) async {
    await _dio.delete('/trains/$id');
  }

  Future<List<TrainStopModel>> getStops({int? trainId}) async {
    final res = await _dio.get(
      '/train-stops',
      queryParameters: trainId != null ? {'trainId': trainId} : null,
    );
    final list = _extractList(res.data);
    return list
        .map((e) => TrainStopModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> createStop(TrainStopModel model) async {
    await _dio.post('/train-stops', data: model.toJson());
  }

  Future<void> updateStop(TrainStopModel model) async {
    await _dio.put('/train-stops/${model.id}', data: model.toJson());
  }

  Future<void> deleteStop(int id) async {
    await _dio.delete('/train-stops/$id');
  }

  Future<List<DeliveryPersonModel>> getDeliveryPersons() async {
    final res = await _dio.get('/delivery-persons');
    final list = _extractList(res.data);
    return list
        .map((e) => DeliveryPersonModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> createDeliveryPerson(DeliveryPersonModel model) async {
    await _dio.post('/delivery-persons', data: model.toJson());
  }

  Future<void> updateDeliveryPerson(DeliveryPersonModel model) async {
    await _dio.put('/delivery-persons/${model.id}', data: model.toJson());
  }

  Future<void> deleteDeliveryPerson(int id) async {
    await _dio.delete('/delivery-persons/$id');
  }

  List<dynamic> _extractList(dynamic data) {
    if (data is List) return data;
    if (data is Map) {
      for (final key in ['data', 'items', 'results']) {
        if (data[key] is List) return data[key] as List;
      }
    }
    return const [];
  }
}
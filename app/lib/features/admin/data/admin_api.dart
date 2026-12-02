import 'package:dio/dio.dart';
import '../models/admin_models.dart';

class AdminApi {
  final Dio _dio;

  AdminApi(this._dio);

  Future<List<TrainModel>> getTrains() async {
    final rows = await _fetchTrainRows();
    return rows.map(_trainFromRow).toList();
  }

  /// GET /trains trả kèm stops[] trong từng tàu — gộp thành 2 list để
  /// tab Ga dừng không cần endpoint list-all (backend không có).
  Future<({List<TrainModel> trains, List<TrainStopModel> stops})>
      getTrainsWithStops() async {
    final rows = await _fetchTrainRows();
    final trains = <TrainModel>[];
    final stops = <TrainStopModel>[];
    for (final row in rows) {
      final train = _trainFromRow(row);
      trains.add(train);
      final rawStops = row['stops'];
      if (rawStops is List) {
        for (final stop in rawStops.whereType<Map<String, dynamic>>()) {
          stops.add(TrainStopModel.fromJson(stop, trainId: train.id));
        }
      }
    }
    return (trains: trains, stops: stops);
  }

  Future<void> createTrain(TrainModel model) async {
    await _dio.post('/trains', data: model.toJson());
  }

  Future<void> updateTrain(TrainModel model) async {
    await _dio.put('/trains/${model.id}', data: model.toJson());
  }

  Future<void> deleteTrain(String id) async {
    await _dio.delete('/trains/$id');
  }

  Future<void> createStop(TrainStopModel model) async {
    await _dio.post(
      '/trains/${model.trainId}/stops',
      data: model.toJson(),
    );
  }

  Future<void> updateStop(TrainStopModel model) async {
    await _dio.put(
      '/trains/${model.trainId}/stops/${model.id}',
      data: model.toJson(),
    );
  }

  Future<void> removeStop(String trainId, String stopId) async {
    await _dio.delete('/trains/$trainId/stops/$stopId');
  }

  Future<dynamic> _fetchTrainRows() async {
    final res = await _dio.get<dynamic>('/trains');
    final data = res.data;
    if (data is List) return data;
    if (data is Map) {
      for (final key in ['data', 'items', 'results']) {
        if (data[key] is List) return data[key];
      }
    }
    return const [];
  }

  TrainModel _trainFromRow(dynamic row) =>
      TrainModel.fromJson(Map<String, dynamic>.from(row as Map));
}

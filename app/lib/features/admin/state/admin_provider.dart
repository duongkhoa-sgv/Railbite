import 'package:flutter/foundation.dart';
import '../data/admin_api.dart';
import '../models/admin_models.dart';

class AdminProvider extends ChangeNotifier {
  final AdminApi _api;

  AdminProvider(this._api);

  bool isLoading = false;
  String? error;

  List<TrainModel> trains = [];
  List<TrainStopModel> stops = [];

  Future<void> loadAll() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      await _loadTrainsAndStops();
      error = null;
    } catch (e) {
      trains = [];
      stops = [];
      error = '$e';
    }
    isLoading = false;
    notifyListeners();
  }

  Future<bool> saveTrain(TrainModel model, {required bool isEdit}) {
    return _runTrainsAction(() async {
      if (isEdit) {
        await _api.updateTrain(model);
      } else {
        await _api.createTrain(model);
      }
    });
  }

  Future<bool> removeTrain(String id) {
    return _runTrainsAction(() => _api.deleteTrain(id));
  }

  Future<bool> saveStop(TrainStopModel model, {required bool isEdit}) {
    return _runTrainsAction(() async {
      if (isEdit) {
        await _api.updateStop(model);
      } else {
        await _api.createStop(model);
      }
    });
  }

  Future<bool> removeStop(String trainId, String stopId) {
    return _runTrainsAction(() => _api.removeStop(trainId, stopId));
  }

  Future<void> _loadTrainsAndStops() async {
    final data = await _api.getTrainsWithStops();
    trains = data.trains;
    stops = data.stops;
  }

  Future<bool> _runTrainsAction(Future<void> Function() action) async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      await action();
      await _loadTrainsAndStops();
      return true;
    } catch (e) {
      error = '$e';
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}

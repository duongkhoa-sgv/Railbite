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
  List<DeliveryPersonModel> deliveryPersons = [];

  Future<void> loadAll() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      trains = await _api.getTrains();
      stops = await _api.getStops();
      deliveryPersons = await _api.getDeliveryPersons();
    } catch (e) {
      error = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> saveTrain(TrainModel model, {required bool isEdit}) async {
    return _runAction(() async {
      if (isEdit) {
        await _api.updateTrain(model);
      } else {
        await _api.createTrain(model);
      }
      trains = await _api.getTrains();
    });
  }

  Future<bool> removeTrain(int id) async {
    return _runAction(() async {
      await _api.deleteTrain(id);
      trains = await _api.getTrains();
    });
  }

  Future<bool> saveStop(TrainStopModel model, {required bool isEdit}) async {
    return _runAction(() async {
      if (isEdit) {
        await _api.updateStop(model);
      } else {
        await _api.createStop(model);
      }
      stops = await _api.getStops();
    });
  }

  Future<bool> removeStop(int id) async {
    return _runAction(() async {
      await _api.deleteStop(id);
      stops = await _api.getStops();
    });
  }

  Future<bool> saveDeliveryPerson(
    DeliveryPersonModel model, {
    required bool isEdit,
  }) async {
    return _runAction(() async {
      if (isEdit) {
        await _api.updateDeliveryPerson(model);
      } else {
        await _api.createDeliveryPerson(model);
      }
      deliveryPersons = await _api.getDeliveryPersons();
    });
  }

  Future<bool> removeDeliveryPerson(int id) async {
    return _runAction(() async {
      await _api.deleteDeliveryPerson(id);
      deliveryPersons = await _api.getDeliveryPersons();
    });
  }

  Future<bool> _runAction(Future<void> Function() action) async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } catch (e) {
      error = e.toString();
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
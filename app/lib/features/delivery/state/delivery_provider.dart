import 'package:flutter/foundation.dart';

import '../../restaurant/data/delivery_persons_api.dart';
import '../data/deliveries_api.dart';
import '../models/delivery.dart';

class DeliveryProvider extends ChangeNotifier {
  DeliveryProvider({
    DeliveriesApi? deliveriesApi,
    DeliveryPersonsApi? deliveryPersonsApi,
  })  : _deliveriesApi = deliveriesApi ?? DeliveriesApi(),
        _deliveryPersonsApi = deliveryPersonsApi ?? DeliveryPersonsApi();

  final DeliveriesApi _deliveriesApi;
  final DeliveryPersonsApi _deliveryPersonsApi;

  bool isLoading = false;
  String? errorMessage;
  List<Delivery> items = const <Delivery>[];
  Delivery? currentOrderDelivery;

  Future<void> loadMyDeliveries() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      items = await _deliveriesApi.getMyDeliveries();
    } catch (e) {
      errorMessage = formatDeliveryApiError(e);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadByOrderId(String orderId) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      currentOrderDelivery = await _deliveriesApi.getByOrderId(orderId.trim());
    } catch (e) {
      errorMessage = formatDeliveryApiError(e);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshCurrentDelivery() async {
    final current = currentOrderDelivery;
    if (current == null) return;
    try {
      final updated = await _deliveriesApi.getByOrderId(current.orderId);
      currentOrderDelivery = updated;
      if (updated != null) {
        items = items
            .map((d) => d.id == updated.id ? updated : d)
            .toList(growable: false);
      }
      notifyListeners();
    } catch (_) {
      return;
    }
  }

  void clear() {
    items = const <Delivery>[];
    currentOrderDelivery = null;
    errorMessage = null;
    isLoading = false;
    notifyListeners();
  }

  Future<bool> assignDelivery({
    required String orderId,
    required String deliveryPersonId,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final created = await _deliveriesApi.assign(
        orderId: orderId.trim(),
        deliveryPersonId: deliveryPersonId.trim(),
      );
      currentOrderDelivery = created;
      items = <Delivery>[created, ...items];
      return true;
    } catch (e) {
      errorMessage = formatDeliveryApiError(e);
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateStatus({
    required String deliveryId,
    required Object status,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final updated = await _deliveriesApi.updateStatus(
        deliveryId: deliveryId,
        status: status,
      );
      currentOrderDelivery = updated;
      items = items
          .map((d) => d.id == deliveryId ? updated : d)
          .toList(growable: false);
      return true;
    } catch (e) {
      errorMessage = formatDeliveryApiError(e);
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<List<dynamic>> loadActiveDeliveryPersons() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final list = await _deliveryPersonsApi.getAll();
      return list.where((p) => p.isActive).toList(growable: false);
    } catch (e) {
      errorMessage = formatDeliveryApiError(e);
      return const <dynamic>[];
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
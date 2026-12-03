import 'package:flutter/foundation.dart';

import '../data/orders_api.dart';
import '../models/order.dart';

class OrderProvider extends ChangeNotifier {
  OrderProvider({OrdersApi? api}) : _api = api ?? OrdersApi();

  final OrdersApi _api;

  bool isLoading = false;
  String? errorMessage;
  List<Order> myOrders = const <Order>[];
  List<Order> restaurantOrders = const <Order>[];

  /// [silent] = true dùng cho polling: không bật vòng xoay, không xóa lỗi cũ.
  Future<void> loadMyOrders({bool silent = false}) async {
    if (!silent) {
      isLoading = true;
      errorMessage = null;
      notifyListeners();
    }

    try {
      myOrders = await _api.getMyOrders();
      if (silent) errorMessage = null;
    } catch (e) {
      if (!silent) errorMessage = formatOrderApiError(e);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadRestaurantOrders({bool silent = false}) async {
    if (!silent) {
      isLoading = true;
      errorMessage = null;
      notifyListeners();
    }

    try {
      restaurantOrders = await _api.getRestaurantOrders();
      if (silent) errorMessage = null;
    } catch (e) {
      if (!silent) errorMessage = formatOrderApiError(e);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<Order?> createOrder({
    required String ticketId,
    required String stopId,
    String? notes,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final created = await _api.create(
        ticketId: ticketId,
        stopId: stopId,
        notes: (notes == null || notes.trim().isEmpty) ? null : notes.trim(),
      );
      myOrders = <Order>[created, ...myOrders];
      return created;
    } catch (e) {
      errorMessage = formatOrderApiError(e);
      return null;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> cancelOrder(String id) =>
      _run(() => _api.cancel(id), passenger: true);

  Future<bool> approveOrder(String id) =>
      _run(() => _api.approve(id), passenger: false);

  Future<bool> rejectOrder(String id) =>
      _run(() => _api.reject(id), passenger: false);

  Future<bool> _run(
    Future<Order> Function() action, {
    required bool passenger,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final updated = await action();
      if (passenger) {
        myOrders = myOrders
            .map((o) => o.id == updated.id ? updated : o)
            .toList(growable: false);
      } else {
        restaurantOrders = restaurantOrders
            .map((o) => o.id == updated.id ? updated : o)
            .toList(growable: false);
      }
      return true;
    } catch (e) {
      errorMessage = formatOrderApiError(e);
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
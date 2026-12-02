import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../data/orders_api.dart';
import '../models/restaurant_order.dart';

class OrdersProvider extends ChangeNotifier {
  OrdersProvider(this._api);

  final OrdersApi _api;

  bool isLoading = false;
  String? error;
  List<RestaurantOrder> orders = [];

  List<RestaurantOrder> get pendingOrders =>
      orders.where((o) => o.isPending).toList();

  List<RestaurantOrder> get dailyOrders =>
      orders.where((o) => o.isCompletedToday).toList();

  Future<void> loadAll() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      orders = await _api.getAll();
    } catch (e) {
      orders = [];
      error = _message(e);
    }
    isLoading = false;
    notifyListeners();
  }

  Future<bool> confirmOrder(String id) async {
    error = null;
    try {
      await _api.confirmOrder(id);
      await loadAll();
      return true;
    } catch (e) {
      error = _message(e);
      notifyListeners();
      return false;
    }
  }

  void clear() {
    orders = [];
    isLoading = false;
    error = null;
    notifyListeners();
  }

  String _message(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map<String, dynamic>) {
        final detail = data['detail'];
        if (detail is String && detail.isNotEmpty) return detail;
      }
    }
    return '$error';
  }
}

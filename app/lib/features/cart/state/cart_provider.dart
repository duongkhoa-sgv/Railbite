import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../home/models/train.dart';
import '../data/cart_api.dart';
import '../models/cart.dart';

class CartProvider extends ChangeNotifier {
  CartProvider(this._api);

  static const _stationKey = 'cart_station';

  final CartApi _api;

  bool isLoading = false;
  String? error;
  Cart? cart;
  List<PlacedOrder> placedOrders = [];
  TrainStop? selectedStation;

  List<CartItem> get items => cart?.items ?? const <CartItem>[];
  num get total => cart?.total ?? 0;
  int get count => cart?.count ?? 0;
  bool get isEmpty => items.isEmpty;
  bool get canCheckout => !isEmpty && selectedStation != null;

  Future<void> load() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      try {
        cart = await _api.getCart();
      } on DioException catch (e) {
        if (e.response?.statusCode == 404) {
          cart = null;
        } else {
          rethrow;
        }
      }
      placedOrders = await _api.getPlacedOrders();
    } catch (e) {
      cart = null;
      placedOrders = const [];
      error = _message(e);
    }
    isLoading = false;
    notifyListeners();
  }

  Future<PlacedOrder?> checkout(String stationName) async {
    error = null;
    try {
      final placed = await _api.checkout(stationName: stationName);
      cart = await _api.getCart();
      placedOrders = await _api.getPlacedOrders();
      notifyListeners();
      return placed;
    } catch (e) {
      error = _message(e);
      notifyListeners();
      return null;
    }
  }

  Future<bool> cancelOrder(String orderId) async {
    error = null;
    try {
      await _api.cancelPlacedOrder(orderId);
      placedOrders = await _api.getPlacedOrders();
      notifyListeners();
      return true;
    } catch (e) {
      error = _message(e);
      notifyListeners();
      return false;
    }
  }

  Future<int> reorder(PlacedOrder order) async {
    error = null;
    var added = 0;
    for (final item in order.items) {
      try {
        cart = await _api.addItem(
          foodId: item.foodId,
          quantity: item.quantity,
        );
        added += item.quantity;
      } catch (e) {
        error = _message(e);
      }
    }
    notifyListeners();
    return added;
  }

  Future<void> loadStation() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_stationKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      selectedStation = TrainStop.fromJson(json);
      notifyListeners();
    } catch (_) {
      selectedStation = null;
    }
  }

  Future<void> setStation(TrainStop? stop) async {
    selectedStation = stop;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    if (stop == null) {
      await prefs.remove(_stationKey);
      return;
    }
    await prefs.setString(
      _stationKey,
      jsonEncode({
        'id': stop.id,
        'stationName': stop.stationName,
        'stopOrder': stop.stopOrder,
        'isDeliveryAvailable': stop.isDeliveryAvailable,
        'arrivalTime': stop.arrivalTime,
        'departureTime': stop.departureTime,
      }),
    );
  }

  Future<bool> addItem({required String foodId, int quantity = 1}) =>
      _run(() => _api.addItem(foodId: foodId, quantity: quantity));

  Future<bool> updateQuantity(String itemId, int quantity) =>
      _run(() => _api.updateItem(itemId: itemId, quantity: quantity));

  Future<bool> removeItem(String itemId) =>
      _run(() => _api.removeItem(itemId));

  Future<bool> clear() => _run(() => _api.clear());

  Future<bool> _run(Future<Cart> Function() action) async {
    error = null;
    try {
      cart = await action();
      notifyListeners();
      return true;
    } catch (e) {
      error = _message(e);
      notifyListeners();
      return false;
    }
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

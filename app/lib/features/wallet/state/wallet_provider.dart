import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../data/wallet_api.dart';
import '../models/wallet.dart';

class WalletProvider extends ChangeNotifier {
  WalletProvider(this._api);

  final WalletApi _api;

  bool isLoading = false;
  String? error;
  WalletBalance? wallet;
  List<WalletTransaction> transactions = [];

  Future<void> load() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      wallet = await _api.getWallet();
      transactions = await _api.getTransactions();
    } catch (e) {
      error = _message(e);
    }
    isLoading = false;
    notifyListeners();
  }

  Future<TopUpChallenge> startQr(num amount) => _api.startQr(amount);

  Future<bool> confirmQr(String challengeId) =>
      _credit(() => _api.confirmQr(challengeId));

  void clearError() {
    error = null;
    notifyListeners();
  }

  Future<bool> _credit(Future<WalletBalance> Function() action) async {
    error = null;
    notifyListeners();
    try {
      wallet = await action();
      transactions = await _api.getTransactions();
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

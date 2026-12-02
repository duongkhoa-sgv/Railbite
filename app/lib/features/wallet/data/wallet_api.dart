import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../models/wallet.dart';

class WalletApi {
  WalletApi({Dio? dio}) : _dio = dio ?? ApiClient.dio;

  final Dio _dio;

  static const String _basePath = '/wallet';

  Future<WalletBalance> getWallet() async {
    final response = await _dio.get<Map<String, dynamic>>(_basePath);
    return WalletBalance.fromJson(response.data ?? const <String, dynamic>{});
  }

  Future<List<WalletTransaction>> getTransactions() async {
    final response = await _dio.get<List<dynamic>>('$_basePath/transactions');
    return (response.data ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(WalletTransaction.fromJson)
        .toList();
  }

  Future<TopUpChallenge> startQr(num amount) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '$_basePath/topup/qr/start',
      data: {'amount': amount},
    );
    return TopUpChallenge.fromJson(response.data ?? const <String, dynamic>{});
  }

  Future<WalletBalance> confirmQr(String challengeId) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '$_basePath/topup/qr/$challengeId/confirm',
    );
    return WalletBalance.fromJson(response.data ?? const <String, dynamic>{});
  }
}

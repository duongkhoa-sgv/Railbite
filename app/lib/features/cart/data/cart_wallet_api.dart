import '../../../core/network/api_client.dart';
import '../models/cart_wallet.dart';

class CartWalletApi {
  final _dio = ApiClient.dio;
  Future<Cart> getCart() async => Cart.fromJson((await _dio.get<Map<String, dynamic>>('/cart')).data!);
  Future<Cart> add(String foodId, int quantity) async => Cart.fromJson((await _dio.post<Map<String, dynamic>>('/cart/items', data: {'foodId': foodId, 'quantity': quantity})).data!);
  Future<Cart> update(String id, int quantity) async => Cart.fromJson((await _dio.put<Map<String, dynamic>>('/cart/items/$id', data: {'quantity': quantity})).data!);
  Future<Cart> remove(String id) async => Cart.fromJson((await _dio.delete<Map<String, dynamic>>('/cart/items/$id')).data!);
  Future<Cart> clear() async => Cart.fromJson((await _dio.delete<Map<String, dynamic>>('/cart/items')).data!);
  Future<num> balance() async => (await _dio.get<Map<String, dynamic>>('/wallet')).data!['balance'] as num;
  Future<void> topUp(num amount) async { await _dio.post('/wallet/top-up', data: {'amount': amount}); }
  Future<List<WalletTransaction>> transactions() async => ((await _dio.get<List<dynamic>>('/wallet/transactions')).data ?? []).map((e) => WalletTransaction.fromJson(e as Map<String, dynamic>)).toList();
}

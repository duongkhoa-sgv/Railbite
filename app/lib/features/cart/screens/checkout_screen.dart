import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/state_views.dart';
import '../data/cart_wallet_api.dart';
import '../models/cart_wallet.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});
  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}
class _CheckoutScreenState extends State<CheckoutScreen> {
  final _api = CartWalletApi();
  late Future<(Cart, num)> _future;
  Future<(Cart, num)> _load() async => (await _api.getCart(), await _api.balance());
  @override
  void initState() { super.initState(); _future = _load(); }
  void _reload() => setState(() => _future = _load());
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Kiểm tra thanh toán')),
    body: FutureBuilder<(Cart, num)>(future: _future, builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
      if (snapshot.hasError || !snapshot.hasData) return ErrorState(message: 'Không kiểm tra được thanh toán.', onRetry: _reload);
      final (cart, balance) = snapshot.data!;
      return ListView(padding: const EdgeInsets.all(16), children: [
        Text('Tổng tiền: ${money(cart.total)}'), Text('Số dư ví: ${money(balance)}'),
        Text(cart.items.isEmpty ? 'Giỏ hàng trống.' : balance >= cart.total ? 'Số dư đủ theo tổng tiền hiện tại.' : 'Số dư không đủ.'),
        if (balance < cart.total) FilledButton(onPressed: () async { await context.push('/home/wallet'); if (mounted) _reload(); }, child: const Text('Nạp thêm tiền')),
        const SizedBox(height: 16), const Text('Chưa tích hợp API tạo đơn hàng. Không có khoản tiền nào bị trừ.'),
        const FilledButton(onPressed: null, child: Text('Đặt hàng (chưa tích hợp)')),
      ]);
    }),
  );
}

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/state_views.dart';
import '../data/cart_wallet_api.dart';
import '../models/cart_wallet.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});
  @override
  State<CartScreen> createState() => _CartScreenState();
}
class _CartScreenState extends State<CartScreen> {
  final _api = CartWalletApi();
  late Future<Cart> _future;
  bool _busy = false;
  @override
  void initState() { super.initState(); _future = _api.getCart(); }
  void _reload() => setState(() => _future = _api.getCart());
  Future<void> _change(Future<Cart> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final cart = await action();
      if (mounted) setState(() => _future = Future.value(cart));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Không cập nhật được giỏ hàng. Hãy tải lại.')));
    } finally { if (mounted) setState(() => _busy = false); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Giỏ hàng'), actions: [IconButton(onPressed: _busy ? null : _reload, icon: const Icon(Icons.refresh))]),
    body: FutureBuilder<Cart>(future: _future, builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
      if (snapshot.hasError || !snapshot.hasData) return ErrorState(message: 'Không tải được giỏ hàng.', onRetry: _reload);
      final cart = snapshot.data!;
      if (cart.items.isEmpty) return const EmptyState(icon: Icons.shopping_cart, message: 'Giỏ hàng trống.');
      return ListView(padding: const EdgeInsets.all(16), children: [
        for (final item in cart.items) Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(item.name, style: Theme.of(context).textTheme.titleMedium),
          Text('${money(item.unitPrice)} × ${item.quantity} = ${money(item.total)}'),
          Row(children: [
            IconButton(onPressed: _busy || item.quantity <= 1 ? null : () => _change(() => _api.update(item.id, item.quantity - 1)), icon: const Icon(Icons.remove)),
            Text('${item.quantity}'),
            IconButton(onPressed: _busy || item.quantity >= 99 ? null : () => _change(() => _api.update(item.id, item.quantity + 1)), icon: const Icon(Icons.add)),
            const Spacer(), IconButton(onPressed: _busy ? null : () => _change(() => _api.remove(item.id)), icon: const Icon(Icons.delete_outline)),
          ]),
        ]))),
        Text('Tổng tiền: ${money(cart.total)}', style: Theme.of(context).textTheme.titleLarge),
        TextButton(onPressed: _busy ? null : () => _change(_api.clear), child: const Text('Xóa toàn bộ giỏ hàng')),
        FilledButton(onPressed: _busy ? null : () async { await context.push('/home/checkout'); if (mounted) _reload(); }, child: const Text('Kiểm tra thanh toán')),
      ]);
    }),
  );
}

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../cart/data/cart_wallet_api.dart';
import '../../../core/widgets/state_views.dart';
import '../data/foods_api.dart';
import '../models/food.dart';

class FoodImage extends StatelessWidget {
  const FoodImage({super.key, required this.url, this.height = 160});
  final String? url;
  final double height;
  @override
  Widget build(BuildContext context) {
    Widget fallback() => SizedBox(height: height, child: const Center(child: Icon(Icons.restaurant, size: 48)));
    if (url == null || url!.isEmpty) return fallback();
    return Image.network(url!, height: height, width: double.infinity, fit: BoxFit.cover,
      errorBuilder: (_, error, stack) => fallback());
  }
}

class FoodDetailScreen extends StatefulWidget {
  const FoodDetailScreen({super.key, required this.id});
  final String id;
  @override
  State<FoodDetailScreen> createState() => _FoodDetailScreenState();
}
class _FoodDetailScreenState extends State<FoodDetailScreen> {
  final _api = FoodsApi();
  final _cart = CartWalletApi();
  bool _busy = false;
  Future<void> _add(Food food) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _cart.add(food.id, 1);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã thêm vào giỏ hàng.')));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Không xác nhận được thao tác. Kiểm tra giỏ hàng.')));
    } finally { if (mounted) setState(() => _busy = false); }
  }
  late Future<Food> _future;
  @override
  void initState() { super.initState(); _future = _api.getFood(widget.id); }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Chi tiết món ăn')),
    body: FutureBuilder<Food>(future: _future, builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
      if (snapshot.hasError || !snapshot.hasData) return ErrorState(message: 'Không tải được món ăn.', onRetry: () => setState(() => _future = _api.getFood(widget.id)));
      final food = snapshot.data!;
      return ListView(padding: const EdgeInsets.all(16), children: [
        ClipRRect(borderRadius: BorderRadius.circular(16), child: FoodImage(url: food.imageUrl, height: 240)),
        const SizedBox(height: 16),
        Text(food.name, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(food.priceLabel, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text('Chuẩn bị: ${food.preparationTimeMinutes} phút'),
        Text(food.isAvailable ? 'Đang phục vụ' : 'Tạm ngừng phục vụ'),
        const SizedBox(height: 16),
        Text(food.description ?? 'Chưa có mô tả.'),
        const SizedBox(height: 16),
        FilledButton(onPressed: _busy || !food.isAvailable ? null : () => _add(food), child: const Text('Thêm vào giỏ hàng')),
        TextButton(onPressed: _busy ? null : () => context.push('/home/cart'), child: const Text('Xem giỏ hàng')),
      ]);
    }),
  );
}

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/food_image.dart';
import '../../../core/widgets/state_views.dart';
import '../../cart/state/cart_provider.dart';
import '../data/foods_api.dart';
import '../models/food.dart';

class FoodDetailScreen extends StatefulWidget {
  const FoodDetailScreen({super.key, required this.id});
  final String id;
  @override
  State<FoodDetailScreen> createState() => _FoodDetailScreenState();
}

class _FoodDetailScreenState extends State<FoodDetailScreen> {
  final _api = FoodsApi();
  late Future<Food> _future;
  int _quantity = 1;

  @override
  void initState() {
    super.initState();
    _future = _api.getFood(widget.id);
  }

  void _reload() => setState(() => _future = _api.getFood(widget.id));

  Future<void> _addToCart(Food food) async {
    final provider = context.read<CartProvider>();
    final ok = await provider.addItem(foodId: food.id, quantity: _quantity);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Đã thêm $_quantity× ${food.name} vào giỏ.'
              : provider.error ?? 'Không thêm được vào giỏ.',
        ),
      ),
    );
    if (ok) setState(() => _quantity = 1);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Food>(
      future: _future,
      builder: (context, snapshot) {
        final food = snapshot.data;
        return Scaffold(
          appBar: AppBar(title: const Text('Chi tiết món ăn')),
          body: _buildBody(context, snapshot),
          bottomNavigationBar:
              food == null ? null : _buildBottomBar(context, food),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, AsyncSnapshot<Food> snapshot) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Center(child: CircularProgressIndicator());
    }
    if (snapshot.hasError || !snapshot.hasData) {
      return ErrorState(message: 'Không tải được món ăn.', onRetry: _reload);
    }
    final food = snapshot.data!;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: FoodImage(url: food.imageUrl, height: 240),
        ),
        const SizedBox(height: 16),
        Text(food.name, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(food.priceLabel, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text('Chuẩn bị: ${food.preparationTimeMinutes} phút'),
        Text(food.isAvailable ? 'Đang phục vụ' : 'Tạm ngừng phục vụ'),
        const SizedBox(height: 16),
        Text(food.description ?? 'Chưa có mô tả.'),
      ],
    );
  }

  Widget _buildBottomBar(BuildContext context, Food food) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(
          top: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.5)),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              IconButton(
                onPressed: _quantity <= 1
                    ? null
                    : () => setState(() => _quantity--),
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Text(
                '$_quantity',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              IconButton(
                onPressed: _quantity >= 99
                    ? null
                    : () => setState(() => _quantity++),
                icon: const Icon(Icons.add_circle_outline),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: food.isAvailable ? () => _addToCart(food) : null,
                  icon: const Icon(Icons.add_shopping_cart),
                  label: Text(
                    food.isAvailable
                        ? 'Thêm vào giỏ'
                        : 'Tạm ngừng phục vụ',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

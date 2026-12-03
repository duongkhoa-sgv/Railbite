import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/state_views.dart';
import '../data/foods_api.dart';
import '../models/food.dart';
import 'food_detail_screen.dart';

class FoodScreen extends StatefulWidget {
  const FoodScreen({super.key, this.stationName});
  final String? stationName;
  @override
  State<FoodScreen> createState() => _FoodScreenState();
}
class _FoodScreenState extends State<FoodScreen> {
  final _api = FoodsApi();
  final _search = TextEditingController();
  String? _categoryId;
  late Future<List<FoodCategory>> _categories;
  late Future<List<Food>> _foods;
  @override
  void initState() { super.initState(); _categories = _api.getCategories(); _foods = _api.getFoods(); }
  void _reload() => setState(() => _foods = _api.getFoods(categoryId: _categoryId, search: _search.text));
  @override
  void dispose() { _search.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Thực đơn'), actions: [IconButton(onPressed: () => context.push('/home/cart'), icon: const Icon(Icons.shopping_cart))]),
    body: Column(children: [
      Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (widget.stationName != null) Text('Ga đã chọn: ${widget.stationName}'),
        TextField(controller: _search, textInputAction: TextInputAction.search,
          onSubmitted: (_) => _reload(), decoration: InputDecoration(labelText: 'Tìm món ăn', suffixIcon: IconButton(icon: const Icon(Icons.search), onPressed: _reload))),
        const SizedBox(height: 12),
        FutureBuilder<List<FoodCategory>>(future: _categories, builder: (context, snapshot) {
          if (snapshot.hasError) return TextButton(onPressed: () => setState(() => _categories = _api.getCategories()), child: const Text('Không tải được danh mục. Thử lại'));
          if (!snapshot.hasData) return const LinearProgressIndicator();
          return SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
            Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: const Text('Tất cả'), selected: _categoryId == null, onSelected: (_) { _categoryId = null; _reload(); })),
            for (final category in snapshot.data!) Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: Text(category.name), selected: _categoryId == category.id, onSelected: (_) { _categoryId = category.id; _reload(); })),
          ]));
        }),
      ])),
      Expanded(child: FutureBuilder<List<Food>>(future: _foods, builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) return ErrorState(message: 'Không tải được thực đơn.', onRetry: _reload);
        final foods = snapshot.data ?? [];
        if (foods.isEmpty) return const EmptyState(icon: Icons.restaurant, message: 'Không tìm thấy món ăn.');
        return RefreshIndicator(onRefresh: () async { _reload(); try { await _foods; } catch (_) {} }, child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.symmetric(horizontal: 16), itemCount: foods.length,
          itemBuilder: (context, index) { final food = foods[index]; return Card(child: ListTile(
            leading: SizedBox(width: 64, child: ClipRRect(borderRadius: BorderRadius.circular(8), child: FoodImage(url: food.imageUrl, height: 64))),
            title: Text(food.name), subtitle: Text('${food.priceLabel} • ${food.preparationTimeMinutes} phút'),
            trailing: const Icon(Icons.chevron_right), onTap: () => context.push('/home/foods/${food.id}'),
          )); },
        ));
      })),
    ]),
  );
}

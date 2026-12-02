import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/food_image.dart';
import '../../../core/widgets/state_views.dart';
import '../data/foods_api.dart';
import '../models/food.dart';

class FoodScreen extends StatefulWidget {
  const FoodScreen({super.key});
  @override
  State<FoodScreen> createState() => _FoodScreenState();
}
class _FoodScreenState extends State<FoodScreen> {
  final _api = FoodsApi();
  final _search = TextEditingController();
  String? _categoryId;
  bool _chipsExpanded = false;
  late Future<List<FoodCategory>> _categories;
  late Future<List<Food>> _foods;
  @override
  void initState() { super.initState(); _categories = _api.getCategories(); _foods = _api.getFoods(); }
  void _reload() => setState(() => _foods = _api.getFoods(categoryId: _categoryId, search: _search.text));
  @override
  void dispose() { _search.dispose(); super.dispose(); }
  Widget _categoryChip(String label, String? id) => ChoiceChip(
    label: Text(label),
    selected: _categoryId == id,
    onSelected: (_) {
      setState(() {
        _categoryId = id;
        _foods = _api.getFoods(categoryId: _categoryId, search: _search.text);
      });
    },
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Thực đơn')),
    body: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(16, 16, 8, 8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        TextField(controller: _search, textInputAction: TextInputAction.search,
          onSubmitted: (_) => _reload(), decoration: InputDecoration(labelText: 'Tìm món ăn', suffixIcon: IconButton(icon: const Icon(Icons.search), onPressed: _reload))),
        const SizedBox(height: 12),
        FutureBuilder<List<FoodCategory>>(future: _categories, builder: (context, snapshot) {
          if (snapshot.hasError) return TextButton(onPressed: () => setState(() => _categories = _api.getCategories()), child: const Text('Không tải được danh mục. Thử lại'));
          if (!snapshot.hasData) return const LinearProgressIndicator();
          final chips = <Widget>[
            _categoryChip('Tất cả', null),
            for (final category in snapshot.data!) _categoryChip(category.name, category.id),
          ];
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: _chipsExpanded
                ? Wrap(spacing: 10, runSpacing: 8, children: chips)
                : SizedBox(height: 48, child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: chips.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (_, index) => Center(child: chips[index]),
                  ))),
            IconButton(
              tooltip: _chipsExpanded ? 'Thu gọn' : 'Mở rộng',
              onPressed: () => setState(() => _chipsExpanded = !_chipsExpanded),
              icon: Icon(_chipsExpanded ? Icons.expand_less : Icons.expand_more),
            ),
          ]);
        }),
      ])),
      Expanded(child: FutureBuilder<List<Food>>(future: _foods, builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) return ErrorState(message: 'Không tải được thực đơn.', onRetry: _reload);
        final foods = snapshot.data ?? [];
        if (foods.isEmpty) return const EmptyState(icon: Icons.restaurant, message: 'Không tìm thấy món ăn.');
        return RefreshIndicator(onRefresh: () async { _reload(); try { await _foods; } catch (_) {} }, child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.fromLTRB(16, 4, 16, 16), itemCount: foods.length,
          itemBuilder: (context, index) => _FoodCard(food: foods[index]),
        ));
      })),
    ]),
  );
}

class _FoodCard extends StatelessWidget {
  const _FoodCard({required this.food});
  final Food food;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.all(10),
        leading: ClipRRect(borderRadius: BorderRadius.circular(12), child: SizedBox(width: 72, height: 72, child: FoodImage(url: food.imageUrl, height: 72))),
        title: Text(food.name, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
        subtitle: Text.rich(TextSpan(children: [
          TextSpan(text: food.priceLabel, style: TextStyle(color: colors.primary, fontWeight: FontWeight.w700)),
          TextSpan(text: ' • ${food.preparationTimeMinutes} phút', style: TextStyle(color: colors.onSurfaceVariant)),
        ])),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push('/home/foods/${food.id}'),
      ),
    );
  }
}

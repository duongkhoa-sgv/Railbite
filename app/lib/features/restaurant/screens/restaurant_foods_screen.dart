import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/food_image.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/state/auth_provider.dart';
import '../../food/data/foods_api.dart';
import '../../food/models/food.dart';
import '../data/restaurant_foods_api.dart';

class RestaurantFoodsScreen extends StatefulWidget {
  const RestaurantFoodsScreen({super.key});

  @override
  State<RestaurantFoodsScreen> createState() => _RestaurantFoodsScreenState();
}

class _RestaurantFoodsScreenState extends State<RestaurantFoodsScreen> {
  final _api = RestaurantFoodsApi();
  final _categoriesApi = FoodsApi();
  late Future<List<Food>> _future;
  late Future<List<FoodCategory>> _categoriesFuture;
  String? _categoryId;
  bool _chipsExpanded = false;

  @override
  void initState() {
    super.initState();
    _future = _api.getAll();
    _categoriesFuture = _categoriesApi.getCategories();
  }

  void _reload() {
    setState(() {
      _future = _api.getAll();
    });
  }

  Future<void> _refresh() async {
    _reload();
    await _future;
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _create() async {
    final created = await _showFoodDialog();
    if (created == true) {
      _reload();
      _showMessage('Đã thêm món ăn.');
    }
  }

  Future<void> _edit(Food food) async {
    final updated = await _showFoodDialog(initial: food);
    if (updated == true) {
      _reload();
      _showMessage('Đã cập nhật món ăn.');
    }
  }

  Future<bool?> _showFoodDialog({Food? initial}) {
    return showDialog<bool>(
      context: context,
      builder: (_) => FoodFormDialog(api: _api, categoriesApi: _categoriesApi, initial: initial),
    );
  }

  Future<void> _toggleAvailable(Food food) async {
    try {
      await _api.setAvailable(id: food.id, available: !food.isAvailable);
      _reload();
      _showMessage(
        food.isAvailable
            ? 'Đã ngừng bán "${food.name}".'
            : 'Đã bật bán "${food.name}".',
      );
    } catch (error) {
      _showMessage(restaurantFoodApiError(error));
    }
  }

  Future<void> _delete(Food food) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa món ăn?'),
        content: Text('"${food.name}" sẽ bị xóa vĩnh viễn. Món sẽ biến mất khỏi thực đơn và giỏ hàng của khách.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    try {
      await _api.remove(id: food.id);
      _reload();
      _showMessage('Đã xóa "${food.name}".');
    } catch (error) {
      _showMessage(restaurantFoodApiError(error));
    }
  }

  Widget _categoryChip(String label, String? id) => ChoiceChip(
        label: Text(label),
        selected: _categoryId == id,
        onSelected: (_) => setState(() => _categoryId = id),
      );

  Widget _buildCategoryBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
      child: FutureBuilder<List<FoodCategory>>(
        future: _categoriesFuture,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Row(
              children: [
                const Expanded(child: Text('Không tải được danh mục.')),
                TextButton(
                  onPressed: () => setState(
                    () => _categoriesFuture = _categoriesApi.getCategories(),
                  ),
                  child: const Text('Thử lại'),
                ),
              ],
            );
          }
          if (!snapshot.hasData) {
            return const SizedBox(
              height: 48,
              child: Center(child: LinearProgressIndicator()),
            );
          }
          final chips = <Widget>[
            _categoryChip('Tất cả', null),
            for (final category in snapshot.data!)
              _categoryChip(category.name, category.id),
          ];
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _chipsExpanded
                    ? Wrap(spacing: 8, runSpacing: 8, children: chips)
                    : SizedBox(
                        height: 48,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: chips.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (_, index) =>
                              Center(child: chips[index]),
                        ),
                      ),
              ),
              IconButton(
                tooltip: _chipsExpanded ? 'Thu gọn' : 'Mở rộng',
                onPressed: () =>
                    setState(() => _chipsExpanded = !_chipsExpanded),
                icon: Icon(
                  _chipsExpanded ? Icons.expand_less : Icons.expand_more,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Thực đơn của quán'),
        actions: [
          IconButton(
            tooltip: 'Tải lại',
            onPressed: _reload,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Đăng xuất',
            onPressed: () async {
              await auth.logout();
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Thêm món',
        onPressed: _create,
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          _buildCategoryBar(context),
          Expanded(
            child: FutureBuilder<List<Food>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return ErrorState(
                    icon: Icons.restaurant_menu,
                    message: restaurantFoodApiError(snapshot.error!),
                    onRetry: _reload,
                  );
                }

                final allFoods = snapshot.data ?? const <Food>[];
                final foods = _categoryId == null
                    ? allFoods
                    : allFoods
                        .where((food) => food.categoryId == _categoryId)
                        .toList();
                if (allFoods.isEmpty) {
                  return EmptyState(
                    icon: Icons.restaurant,
                    message: 'Chưa có món ăn nào.',
                    actionLabel: 'Thêm món',
                    onAction: _create,
                  );
                }
                if (foods.isEmpty) {
                  return const EmptyState(
                    icon: Icons.filter_alt_off,
                    message: 'Không có món trong danh mục này.',
                  );
                }

                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                    itemCount: foods.length,
                    itemBuilder: (context, index) {
                      final food = foods[index];
                final colors = Theme.of(context).colorScheme;
                final text = Theme.of(context).textTheme;
                final available = food.isAvailable;

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: SizedBox(
                            width: 56,
                            height: 56,
                            child: FoodImage(url: food.imageUrl, height: 56),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                food.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${food.priceLabel} · ${food.preparationTimeMinutes} phút',
                                style: text.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Chip(
                                label: Text(available ? 'Đang bán' : 'Ngừng bán'),
                                backgroundColor: available
                                    ? colors.secondaryContainer
                                    : colors.surfaceContainerHighest,
                                side: BorderSide.none,
                                visualDensity: VisualDensity.compact,
                                labelStyle: text.labelSmall?.copyWith(
                                  color: available
                                      ? colors.onSecondaryContainer
                                      : colors.onSurfaceVariant,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        PopupMenuButton<String>(
                          onSelected: (action) {
                            switch (action) {
                              case 'edit':
                                _edit(food);
                              case 'toggle':
                                _toggleAvailable(food);
                              case 'delete':
                                _delete(food);
                            }
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(
                              value: 'edit',
                              child: Text('Sửa món'),
                            ),
                            PopupMenuItem(
                              value: 'toggle',
                              child: Text(available ? 'Ngừng bán' : 'Bật bán'),
                            ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: Text('Xóa'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
          ),
        ],
      ),
    );
  }
}

class FoodFormDialog extends StatefulWidget {
  const FoodFormDialog({
    super.key,
    required this.api,
    required this.categoriesApi,
    this.initial,
  });

  final RestaurantFoodsApi api;
  final FoodsApi categoriesApi;
  final Food? initial;

  @override
  State<FoodFormDialog> createState() => _FoodFormDialogState();
}

class _FoodFormDialogState extends State<FoodFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _prepTimeController;
  String? _categoryId;
  String _imageUrl = '';
  XFile? _pickedFile;
  bool _isAvailable = true;
  bool _busy = false;
  String? _error;
  late final Future<List<FoodCategory>> _categories;

  bool get _isCreate => widget.initial == null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _nameController = TextEditingController(text: initial?.name ?? '');
    _priceController = TextEditingController(
      text: initial == null ? '' : initial.price.round().toString(),
    );
    _descriptionController = TextEditingController(
      text: initial?.description ?? '',
    );
    _imageUrl = initial?.imageUrl ?? '';
    _prepTimeController = TextEditingController(
      text: (initial?.preparationTimeMinutes ?? 15).toString(),
    );
    _categoryId = initial?.categoryId;
    _isAvailable = initial?.isAvailable ?? true;
    _categories = widget.categoriesApi.getCategories();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    _prepTimeController.dispose();
    super.dispose();
  }

  Future<void> _pickAndUpload() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (picked == null) return;
      setState(() {
        _busy = true;
        _error = null;
      });
      final url = await widget.api.uploadImage(picked);
      if (!mounted) return;
      setState(() {
        _pickedFile = picked;
        _imageUrl = url;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = restaurantFoodApiError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _clearImage() {
    setState(() {
      _imageUrl = '';
      _pickedFile = null;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final price = int.parse(_priceController.text.trim());
      final prepTime = int.parse(_prepTimeController.text.trim());
      final description = _descriptionController.text.trim();
      final imageUrl = _imageUrl.isEmpty ? null : _imageUrl;

      if (_isCreate) {
        await widget.api.create(
          categoryId: _categoryId!,
          name: _nameController.text.trim(),
          price: price,
          description: description.isEmpty ? null : description,
          imageUrl: imageUrl,
          preparationTimeMinutes: prepTime,
          isAvailable: _isAvailable,
        );
      } else {
        await widget.api.update(
          id: widget.initial!.id,
          categoryId: _categoryId!,
          name: _nameController.text.trim(),
          price: price,
          description: description.isEmpty ? null : description,
          imageUrl: imageUrl,
          preparationTimeMinutes: prepTime,
          isAvailable: _isAvailable,
        );
      }

      if (!mounted) {
        return;
      }
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _error = restaurantFoodApiError(error));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isCreate ? 'Thêm món ăn' : 'Sửa món ăn'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Tên món'),
                validator: (value) =>
                    (value?.trim().isEmpty ?? true) ? 'Nhập tên món' : null,
              ),
              const SizedBox(height: 12),
              FutureBuilder<List<FoodCategory>>(
                future: _categories,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Text('Không tải được danh mục.');
                  }
                  final categories = snapshot.data ?? const <FoodCategory>[];
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const LinearProgressIndicator();
                  }
                  return DropdownButtonFormField<String>(
                    initialValue: _categoryId,
                    decoration: const InputDecoration(labelText: 'Danh mục'),
                    items: categories
                        .map(
                          (category) => DropdownMenuItem<String>(
                            value: category.id,
                            child: Text(category.name),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setState(() => _categoryId = value),
                    validator: (value) =>
                        value == null ? 'Chọn danh mục' : null,
                  );
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _priceController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Giá (VNĐ)'),
                validator: (value) {
                  final price = int.tryParse((value ?? '').trim());
                  if (price == null || price <= 0) {
                    return 'Nhập giá nguyên dương (VNĐ)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _prepTimeController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Thời gian chuẩn bị (phút)',
                ),
                validator: (value) {
                  final minutes = int.tryParse((value ?? '').trim());
                  if (minutes == null || minutes <= 0) {
                    return 'Nhập số phút hợp lệ';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Mô tả (tuỳ chọn)'),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  height: 120,
                  width: double.infinity,
                  child: _pickedFile != null
                      ? Image.file(
                          File(_pickedFile!.path),
                          height: 120,
                          fit: BoxFit.cover,
                        )
                      : FoodImage(url: _imageUrl, height: 120),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _pickAndUpload,
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Chọn ảnh'),
                  ),
                  if (_imageUrl.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: _busy ? null : _clearImage,
                      child: const Text('Xoá ảnh'),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Đang bán'),
                value: _isAvailable,
                onChanged: (value) => setState(() => _isAvailable = value),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                InlineError(message: _error!),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context, false),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(_busy ? 'Đang lưu...' : 'Lưu'),
        ),
      ],
    );
  }
}

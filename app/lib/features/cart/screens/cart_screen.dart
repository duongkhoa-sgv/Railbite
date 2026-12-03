import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/currency.dart';
import '../../../core/widgets/food_image.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/state/auth_provider.dart';
import '../../home/models/train.dart';
import '../models/cart.dart';
import '../state/cart_provider.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CartProvider>().load();
    });
  }

  Future<void> _confirmClear() async {
    final provider = context.read<CartProvider>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa toàn bộ giỏ hàng?'),
        content: const Text('Tất cả món trong giỏ sẽ bị xóa.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed == true) await provider.clear();
  }

  Future<void> _pickStation() async {
    final provider = context.read<CartProvider>();
    final selected = await context.push<TrainStop>('/home/station');
    if (selected != null) await provider.setStation(selected);
  }

  Future<void> _checkout() async {
    final provider = context.read<CartProvider>();
    final station = provider.selectedStation;
    if (!provider.canCheckout || station == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xác nhận thanh toán'),
        content: Text(
          '${provider.count} món · ${formatVnd(provider.total)}\n'
          'Ga nhận: ${station.stationName}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Thanh toán'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final placed = await provider.checkout(station.stationName);
    if (!mounted) return;

    if (placed == null) {
      final goTopUp = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Không thanh toán được'),
          content: Text(provider.error ?? 'Đã có lỗi xảy ra.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Đóng'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Nạp tiền'),
            ),
          ],
        ),
      );
      if (goTopUp == true && mounted) {
        await context.push('/home/settings/topup');
        if (mounted) await context.read<AuthProvider>().refreshProfile();
      }
      return;
    }

    await context.read<AuthProvider>().refreshProfile();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Thanh toán thành công'),
        content: Text(
          'Đã thanh toán ${formatVnd(placed.totalAmount)}. '
          'Đơn đã được lưu bên dưới.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _reorder(PlacedOrder order) async {
    final provider = context.read<CartProvider>();
    final added = await provider.reorder(order);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          added > 0
              ? 'Đã thêm $added món vào giỏ.'
              : provider.error ?? 'Không thể đặt lại đơn.',
        ),
      ),
    );
  }

  Future<void> _cancel(PlacedOrder order) async {
    final provider = context.read<CartProvider>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hủy đơn hàng?'),
        content: Text(
          'Đơn tại ${order.stationName} sẽ bị hủy và hoàn lại '
          '${order.totalLabel} vào ví.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Không'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Hủy đơn'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final ok = await provider.cancelOrder(order.id);
    if (!mounted) return;
    if (ok) {
      await context.read<AuthProvider>().refreshProfile();
    }
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Đã hủy đơn và hoàn tiền.'
              : provider.error ?? 'Không thể hủy đơn.',
        ),
      ),
    );
  }

  Widget _buildStationSection(BuildContext context, CartProvider provider) {
    final colors = Theme.of(context).colorScheme;
    final station = provider.selectedStation;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
      child: Card(
        margin: EdgeInsets.zero,
        child: station == null
            ? ListTile(
                leading: Icon(Icons.train_outlined, color: colors.outline),
                title: const Text('Ga nhận món'),
                subtitle: const Text('Chưa chọn ga'),
                trailing: FilledButton.tonal(
                  onPressed: _pickStation,
                  child: const Text('Chọn ga'),
                ),
              )
            : ListTile(
                leading: Icon(Icons.train, color: colors.primary),
                title: const Text('Ga nhận món'),
                subtitle: Text(station.stationName),
                trailing: TextButton(
                  onPressed: _pickStation,
                  child: const Text('Đổi'),
                ),
              ),
      ),
    );
  }

  List<Widget> _buildContent(BuildContext context, CartProvider provider) {
    final colors = Theme.of(context).colorScheme;
    return [
      if (provider.isEmpty)
        const SizedBox(
          height: 220,
          child: EmptyState(
            icon: Icons.shopping_cart_outlined,
            message: 'Giỏ hàng trống.',
          ),
        ),
      for (final item in provider.items) _CartItemCard(item: item),
      if (!provider.isEmpty) _buildStationSection(context, provider),
      const SizedBox(height: 8),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
        child: Text(
          'Đơn đã đặt',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
      ),
      if (provider.placedOrders.isEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Text(
            'Chưa có đơn nào.',
            style: TextStyle(color: colors.onSurfaceVariant),
          ),
        )
      else
        for (final order in provider.placedOrders)
          _PlacedOrderCard(
            order: order,
            onReorder: () => _reorder(order),
            onCancel: () => _cancel(order),
          ),
      const SizedBox(height: 12),
    ];
  }

  Widget _buildBottomBar(BuildContext context, CartProvider provider) {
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
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Tổng cộng',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                    ),
                    Text(
                      formatVnd(provider.total),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: provider.canCheckout ? _checkout : null,
                icon: const Icon(Icons.payments_outlined),
                label: const Text('Thanh toán'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CartProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Giỏ hàng'),
        actions: [
          IconButton(
            tooltip: 'Tải lại',
            onPressed: provider.isLoading ? null : () => provider.load(),
            icon: const Icon(Icons.refresh),
          ),
          if (!provider.isEmpty)
            IconButton(
              tooltip: 'Xóa tất cả',
              onPressed: _confirmClear,
              icon: const Icon(Icons.delete_sweep_outlined),
            ),
        ],
      ),
      body: Column(
        children: [
          if (provider.error != null)
            MaterialBanner(
              content: Text(provider.error!),
              actions: [
                TextButton(
                  onPressed: () => provider.load(),
                  child: const Text('Thử lại'),
                ),
              ],
            ),
          if (provider.isLoading) const LinearProgressIndicator(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => provider.load(),
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: _buildContent(context, provider),
              ),
            ),
          ),
          _buildBottomBar(context, provider),
        ],
      ),
    );
  }
}

class _CartItemCard extends StatelessWidget {
  const _CartItemCard({required this.item});

  final CartItem item;

  @override
  Widget build(BuildContext context) {
    final provider = context.read<CartProvider>();
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 72,
                child: FoodImage(url: item.imageUrl, height: 72),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.unitPriceLabel,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: item.quantity <= 1
                            ? null
                            : () => provider.updateQuantity(
                                  item.id,
                                  item.quantity - 1,
                                ),
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      Text(
                        '${item.quantity}',
                        style: theme.textTheme.titleSmall,
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: item.quantity >= 99
                            ? null
                            : () => provider.updateQuantity(
                                  item.id,
                                  item.quantity + 1,
                                ),
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  item.totalLabel,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.primary,
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Xóa món',
                  onPressed: () => provider.removeItem(item.id),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PlacedOrderCard extends StatelessWidget {
  const _PlacedOrderCard({
    required this.order,
    required this.onReorder,
    required this.onCancel,
  });

  final PlacedOrder order;
  final VoidCallback onReorder;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.receipt_long, size: 18, color: colors.outline),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    order.stationName,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                _StatusChip(order: order),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              order.createdLabel,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            if (order.items.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(order.itemsLabel, style: theme.textTheme.bodySmall),
            ],
            const SizedBox(height: 4),
            Row(
              children: [
                Text(
                  order.totalLabel,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.primary,
                  ),
                ),
                const Spacer(),
                if (order.status == 'Delivered' || order.status == 'Cancelled')
                  TextButton.icon(
                    onPressed: onReorder,
                    icon: const Icon(Icons.replay, size: 18),
                    label: const Text('Đặt lại'),
                  )
                else
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.error,
                    ),
                    onPressed: onCancel,
                    icon: const Icon(Icons.close, size: 18),
                    label: const Text('Hủy đơn'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.order});

  final PlacedOrder order;

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(order.status, Theme.of(context).colorScheme);
    final attempts = order.failedDeliveryAttempts;
    final label = attempts <= 0
        ? order.statusLabel
        : order.status == 'DeliveryFailed'
            ? '${order.statusLabel} ($attempts/2)'
            : order.status == 'Cancelled' && attempts >= 2
                ? '${order.statusLabel} ($attempts/2)'
                : '${order.statusLabel} · $attempts lần thất bại';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

Color _statusColor(String status, ColorScheme colors) => switch (status) {
      'Pending' => const Color(0xFFE65100),
      'Approved' => const Color(0xFF1565C0),
      'Preparing' => const Color(0xFF6A1B9A),
      'OutForDelivery' => const Color(0xFF00838F),
      'Delivered' => const Color(0xFF2E7D32),
      'DeliveryFailed' || 'Cancelled' || 'Rejected' => colors.error,
      _ => colors.outline,
    };

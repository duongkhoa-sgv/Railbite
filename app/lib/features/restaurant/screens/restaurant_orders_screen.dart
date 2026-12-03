import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/state_views.dart';
import '../../delivery/state/delivery_provider.dart';
import '../models/delivery_person.dart';
import '../models/restaurant_order.dart';
import '../state/orders_provider.dart';

class RestaurantOrdersScreen extends StatefulWidget {
  const RestaurantOrdersScreen({super.key});

  @override
  State<RestaurantOrdersScreen> createState() => _RestaurantOrdersScreenState();
}

class _RestaurantOrdersScreenState extends State<RestaurantOrdersScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<OrdersProvider>().loadAll();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OrdersProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Đơn hàng'),
        actions: [
          IconButton(
            onPressed: provider.isLoading ? null : () => provider.loadAll(),
            icon: const Icon(Icons.refresh),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Pending'),
            Tab(text: 'Daily'),
            Tab(text: 'All'),
          ],
        ),
      ),
      body: Column(
        children: [
          if (provider.error != null)
            MaterialBanner(
              content: Text(provider.error!),
              actions: [
                TextButton(
                  onPressed: () => provider.loadAll(),
                  child: const Text('Thử lại'),
                ),
              ],
            ),
          if (provider.isLoading) const LinearProgressIndicator(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildList(context, provider.pendingOrders,
                    'Không có đơn đang xử lý.'),
                _buildList(context, provider.dailyOrders,
                    'Chưa có đơn hoàn thành/hủy hôm nay.'),
                _buildList(context, provider.orders, 'Chưa có đơn hàng.'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList(
    BuildContext context,
    List<RestaurantOrder> orders,
    String emptyMessage,
  ) {
    if (orders.isEmpty) {
      return EmptyState(icon: Icons.receipt_long, message: emptyMessage);
    }
    return RefreshIndicator(
      onRefresh: () => context.read<OrdersProvider>().loadAll(),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: orders.length,
        itemBuilder: (context, index) {
          final order = orders[index];
          return _OrderCard(
            order: order,
            onConfirm: () => _confirm(order),
            onAssign: () => _assign(order),
          );
        },
      ),
    );
  }

  Future<void> _confirm(RestaurantOrder order) async {
    final provider = context.read<OrdersProvider>();
    final ok = await provider.confirmOrder(order.id);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          ok ? 'Đã xác nhận đơn hàng.' : provider.error ?? 'Không xác nhận được.',
        ),
      ),
    );
  }

  Future<void> _assign(RestaurantOrder order) async {
    final deliveryProvider = context.read<DeliveryProvider>();
    final shippers = (await deliveryProvider.loadActiveDeliveryPersons())
        .whereType<DeliveryPerson>()
        .toList();
    if (!mounted) return;
    if (shippers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Chưa có nhân viên giao hàng đang hoạt động.'),
        ),
      );
      return;
    }
    final selected = await showDialog<DeliveryPerson>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Chọn nhân viên giao hàng'),
        children: [
          for (final shipper in shippers)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(shipper),
              child: Text('${shipper.name} (${shipper.phone})'),
            ),
        ],
      ),
    );
    if (selected == null || !mounted) return;
    final ok = await deliveryProvider.assignDelivery(
      orderId: order.id,
      deliveryPersonId: selected.id,
    );
    if (!mounted) return;
    if (ok) await context.read<OrdersProvider>().loadAll();
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Đã phân công giao hàng.'
              : deliveryProvider.errorMessage ?? 'Lỗi phân công',
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({
    required this.order,
    this.onConfirm,
    this.onAssign,
  });

  final RestaurantOrder order;
  final VoidCallback? onConfirm;
  final VoidCallback? onAssign;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final notes = order.notes?.trim() ?? '';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    order.orderNumber,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                _StatusChip(order: order),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              order.totalLabel,
              style: theme.textTheme.titleMedium?.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            _InfoRow(icon: Icons.schedule, text: 'Tạo: ${order.createdLabel}'),
            if (order.isDelivered) ...[
              const SizedBox(height: 4),
              _InfoRow(
                icon: Icons.delivery_dining,
                text: 'Giao: ${order.updatedLabel}',
              ),
            ],
            if (order.items.isNotEmpty) ...[
              const SizedBox(height: 4),
              _InfoRow(icon: Icons.restaurant, text: order.itemsLabel),
            ],
            if (order.passengerName.isNotEmpty) ...[
              const SizedBox(height: 4),
              _InfoRow(icon: Icons.person_outline, text: order.passengerName),
            ],
            if (order.deliveryAddress != null &&
                order.deliveryAddress!.trim().isNotEmpty) ...[
              const SizedBox(height: 4),
              _InfoRow(
                icon: Icons.location_on_outlined,
                text: 'Ga nhận: ${order.deliveryAddress!.trim()}',
              ),
            ],
            if (order.deliveryPersonName != null &&
                order.deliveryPersonName!.trim().isNotEmpty) ...[
              const SizedBox(height: 4),
              _InfoRow(
                icon: Icons.local_shipping_outlined,
                text: 'Shipper: ${order.deliveryPersonName!.trim()}',
              ),
            ],
            if (notes.isNotEmpty) ...[
              const SizedBox(height: 4),
              _InfoRow(
                icon: Icons.sticky_note_2_outlined,
                text: 'Ghi chú: $notes',
              ),
            ],
            if (order.status == 'Pending' && onConfirm != null) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonal(
                  onPressed: onConfirm,
                  child: const Text('Xác nhận'),
                ),
              ),
            ] else if (order.status == 'Approved' && onAssign != null) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonal(
                  onPressed: onAssign,
                  child: const Text('Phân công giao hàng'),
                ),
              ),
            ] else if (order.status == 'DeliveryFailed' && onAssign != null) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonal(
                  onPressed: onAssign,
                  child: const Text('Phân công lại'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.order});

  final RestaurantOrder order;

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(order.status, Theme.of(context).colorScheme);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        order.status == 'DeliveryFailed' && order.failedDeliveryAttempts > 0
            ? '${order.statusLabel} (${order.failedDeliveryAttempts}/2)'
            : order.statusLabel,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: colors.outline),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 13, color: colors.onSurfaceVariant),
          ),
        ),
      ],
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

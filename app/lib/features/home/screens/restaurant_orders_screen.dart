import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/state_views.dart';
import '../../delivery/state/delivery_provider.dart';
import '../../restaurant/models/delivery_person.dart';
import '../models/order.dart';
import '../state/order_provider.dart';

class RestaurantOrdersScreen extends StatefulWidget {
  const RestaurantOrdersScreen({super.key});

  @override
  State<RestaurantOrdersScreen> createState() => _RestaurantOrdersScreenState();
}

class _RestaurantOrdersScreenState extends State<RestaurantOrdersScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<OrderProvider>().loadRestaurantOrders();
    });
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted) return;
      context.read<OrderProvider>().loadRestaurantOrders(silent: true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _approve(Order order) async {
    final provider = context.read<OrderProvider>();
    final ok = await provider.approveOrder(order.id);
    if (!mounted) return;
    _toast(
      ok
          ? 'Đã duyệt đơn ${order.orderNumber}'
          : (provider.errorMessage ?? 'Không duyệt được đơn.'),
    );
  }

  Future<void> _reject(Order order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Từ chối đơn?'),
        content: Text(
          'Từ chối đơn ${order.orderNumber}? Tiền sẽ được hoàn lại cho hành khách.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Không'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Từ chối'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final provider = context.read<OrderProvider>();
    final ok = await provider.rejectOrder(order.id);
    if (!mounted) return;
    _toast(
      ok
          ? 'Đã từ chối đơn ${order.orderNumber}'
          : (provider.errorMessage ?? 'Không từ chối được đơn.'),
    );
  }

  Future<void> _assign(Order order) async {
    final delivery = context.read<DeliveryProvider>();
    final orders = context.read<OrderProvider>();

    final shippers =
        (await delivery.loadActiveDeliveryPersons()).cast<DeliveryPerson>();
    if (!mounted) return;
    if (shippers.isEmpty) {
      _toast(
        delivery.errorMessage ?? 'Chưa có nhân viên giao hàng đang hoạt động.',
      );
      return;
    }

    String selected = shippers.first.id;
    final shipperId = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text('Chọn nhân viên giao hàng'),
          content: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: shippers
                .map(
                  (s) => ChoiceChip(
                    label: Text('${s.name} (${s.phone})'),
                    selected: selected == s.id,
                    onSelected: (_) => setLocal(() => selected = s.id),
                  ),
                )
                .toList(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(selected),
              child: const Text('Phân công'),
            ),
          ],
        ),
      ),
    );
    if (shipperId == null || !mounted) return;

    final ok = await delivery.assignDelivery(
      orderId: order.id,
      deliveryPersonId: shipperId,
    );
    if (!mounted) return;
    if (ok) {
      await orders.loadRestaurantOrders(silent: true);
    }
    if (!mounted) return;
    _toast(
      ok
          ? 'Đã phân công giao hàng cho đơn ${order.orderNumber}'
          : (delivery.errorMessage ?? 'Không phân công được.'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OrderProvider>();
    final orders = provider.restaurantOrders;

    Widget body;
    if (provider.isLoading && orders.isEmpty) {
      body = const Center(child: CircularProgressIndicator());
    } else if (provider.errorMessage != null && orders.isEmpty) {
      body = ErrorState(
        message: provider.errorMessage!,
        onRetry: provider.loadRestaurantOrders,
      );
    } else if (orders.isEmpty) {
      body = const EmptyState(
        icon: Icons.receipt_long_outlined,
        message: 'Chưa có đơn hàng nào.',
      );
    } else {
      body = RefreshIndicator(
        onRefresh: provider.loadRestaurantOrders,
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          itemCount: orders.length,
          itemBuilder: (context, index) {
            final order = orders[index];
            return _RestaurantOrderCard(
              order: order,
              busy: provider.isLoading,
              onApprove: () => _approve(order),
              onReject: () => _reject(order),
              onAssign: () => _assign(order),
            );
          },
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Quản lý đơn hàng')),
      body: body,
    );
  }
}

class _RestaurantOrderCard extends StatelessWidget {
  const _RestaurantOrderCard({
    required this.order,
    required this.busy,
    required this.onApprove,
    required this.onReject,
    required this.onAssign,
  });

  final Order order;
  final bool busy;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final VoidCallback onAssign;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    order.orderNumber,
                    style: text.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Chip(label: Text(order.statusLabel)),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Khách: ${order.passengerName}',
              style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 8),
            for (final item in order.items)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text('${item.quantity} x ${item.foodName}'),
              ),
            const SizedBox(height: 8),
            Text(
              'Tổng: ${order.totalLabel}',
              style: text.titleSmall?.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (order.deliveryAddress != null)
              Text(
                'Giao đến: ${order.deliveryAddress}',
                style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
              ),
            if (order.notes != null && order.notes!.isNotEmpty)
              Text(
                'Ghi chú: ${order.notes}',
                style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
              ),
            if (order.deliveryPersonName != null)
              Text(
                'Người giao: ${order.deliveryPersonName}',
                style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
              ),
            if (order.isPending) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: busy ? null : onReject,
                      icon: const Icon(Icons.close),
                      label: const Text('Từ chối'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: busy ? null : onApprove,
                      icon: const Icon(Icons.check),
                      label: const Text('Duyệt'),
                    ),
                  ),
                ],
              ),
            ] else if (order.isApproved) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: busy ? null : onAssign,
                  icon: const Icon(Icons.delivery_dining),
                  label: const Text('Phân công giao hàng'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
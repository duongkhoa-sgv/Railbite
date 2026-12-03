import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/state_views.dart';
import '../models/order.dart';
import '../state/order_provider.dart';

class MyOrdersScreen extends StatefulWidget {
  const MyOrdersScreen({super.key});

  @override
  State<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends State<MyOrdersScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<OrderProvider>().loadMyOrders();
    });
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted) return;
      final provider = context.read<OrderProvider>();
      final hasActive = provider.myOrders.any((o) => !o.isFinished);
      if (hasActive) {
        provider.loadMyOrders(silent: true);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _cancel(Order order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hủy đơn?'),
        content: Text('Hủy đơn ${order.orderNumber}? Tiền sẽ được hoàn vào ví.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Không'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hủy đơn'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final provider = context.read<OrderProvider>();
    final ok = await provider.cancelOrder(order.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Đã hủy đơn ${order.orderNumber}'
              : (provider.errorMessage ?? 'Không hủy được đơn.'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OrderProvider>();
    final orders = provider.myOrders;

    Widget body;
    if (provider.isLoading && orders.isEmpty) {
      body = const Center(child: CircularProgressIndicator());
    } else if (provider.errorMessage != null && orders.isEmpty) {
      body = ErrorState(
        message: provider.errorMessage!,
        onRetry: provider.loadMyOrders,
      );
    } else if (orders.isEmpty) {
      body = const EmptyState(
        icon: Icons.receipt_long_outlined,
        message: 'Bạn chưa có đơn hàng nào.',
      );
    } else {
      body = RefreshIndicator(
        onRefresh: provider.loadMyOrders,
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          itemCount: orders.length,
          itemBuilder: (context, index) => _OrderCard(
            order: orders[index],
            busy: provider.isLoading,
            onCancel: () => _cancel(orders[index]),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Đơn hàng của tôi')),
      body: body,
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({
    required this.order,
    required this.busy,
    required this.onCancel,
  });

  final Order order;
  final bool busy;
  final VoidCallback onCancel;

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
            Text(
              'Vé: ${order.pnrNumber}',
              style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            ),
            if (order.deliveryPersonName != null)
              Text(
                'Người giao: ${order.deliveryPersonName}',
                style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
              ),
            if (order.isPending) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: busy ? null : onCancel,
                  icon: const Icon(Icons.close),
                  label: const Text('Hủy đơn'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
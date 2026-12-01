import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../restaurant/models/delivery_person.dart';
import '../models/delivery.dart';
import '../state/delivery_provider.dart';

class DeliveryScreen extends StatefulWidget {
  const DeliveryScreen({super.key, required this.role});

  final String role; // 'Restaurant' hoặc 'DeliveryPerson'

  @override
  State<DeliveryScreen> createState() => _DeliveryScreenState();
}

class _DeliveryScreenState extends State<DeliveryScreen> {
  final _orderIdController = TextEditingController();
  List<DeliveryPerson> _shippers = const <DeliveryPerson>[];
  String? _selectedShipperId;

  bool get _isRestaurant => widget.role == 'Restaurant';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initLoad());
  }

  Future<void> _initLoad() async {
    final provider = context.read<DeliveryProvider>();
    if (_isRestaurant) {
      final shippers = await provider.loadActiveDeliveryPersons();
      if (!mounted) return;
      setState(() {
        _shippers = shippers.cast<DeliveryPerson>();
        if (_shippers.isNotEmpty) {
          _selectedShipperId ??= _shippers.first.id;
        }
      });
    } else {
      await provider.loadMyDeliveries();
    }
  }

  @override
  void dispose() {
    _orderIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DeliveryProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(_isRestaurant ? 'Phân công giao hàng' : 'Đơn giao của tôi'),
        actions: [
          IconButton(
            onPressed: _initLoad,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _isRestaurant
          ? _buildRestaurantView(context, provider)
          : _buildDeliveryPersonView(context, provider),
    );
  }

  Widget _buildRestaurantView(BuildContext context, DeliveryProvider provider) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          controller: _orderIdController,
          decoration: const InputDecoration(
            labelText: 'Mã đơn hàng (Order ID)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _selectedShipperId,
          decoration: const InputDecoration(
            labelText: 'Chọn nhân viên giao hàng',
            border: OutlineInputBorder(),
          ),
          items: _shippers
              .map(
                (s) => DropdownMenuItem<String>(
                  value: s.id,
                  child: Text('${s.name} (${s.phone})'),
                ),
              )
              .toList(),
          onChanged: (val) => setState(() => _selectedShipperId = val),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: FilledButton(
                onPressed: provider.isLoading || _selectedShipperId == null
                    ? null
                    : () async {
                        final ok = await provider.assignDelivery(
                          orderId: _orderIdController.text,
                          deliveryPersonId: _selectedShipperId!,
                        );
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              ok
                                  ? 'Đã phân công giao hàng.'
                                  : (provider.errorMessage ?? 'Lỗi phân công'),
                            ),
                          ),
                        );
                      },
                child: const Text('Phân công'),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: provider.isLoading
                  ? null
                  : () => provider.loadByOrderId(_orderIdController.text),
              child: const Text('Tra cứu đơn'),
            ),
          ],
        ),
        if (provider.errorMessage != null) ...[
          const SizedBox(height: 12),
          Text(
            provider.errorMessage!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        if (provider.currentOrderDelivery != null) ...[
          const SizedBox(height: 16),
          _DeliveryCard(delivery: provider.currentOrderDelivery!),
        ],
      ],
    );
  }

  Widget _buildDeliveryPersonView(
    BuildContext context,
    DeliveryProvider provider,
  ) {
    if (provider.isLoading && provider.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.errorMessage != null && provider.items.isEmpty) {
      return Center(child: Text(provider.errorMessage!));
    }

    if (provider.items.isEmpty) {
      return const Center(child: Text('Chưa có đơn giao nào được phân công.'));
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: provider.items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = provider.items[index];
        return _DeliveryCard(
          delivery: item,
          onNextStatus: _nextStatusFor(item.status),
          onUpdateStatus: (nextStatus) async {
            final ok = await provider.updateStatus(
              deliveryId: item.id,
              status: nextStatus,
            );
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  ok
                      ? 'Đã cập nhật trạng thái: $nextStatus'
                      : (provider.errorMessage ?? 'Cập nhật thất bại'),
                ),
              ),
            );
          },
        );
      },
    );
  }

  String? _nextStatusFor(String current) {
    switch (current) {
      case 'Assigned':
        return 'PickedUp';
      case 'PickedUp':
        return 'Delivered';
      default:
        return null;
    }
  }
}

class _DeliveryCard extends StatelessWidget {
  const _DeliveryCard({
    required this.delivery,
    this.onNextStatus,
    this.onUpdateStatus,
  });

  final Delivery delivery;
  final String? onNextStatus;
  final Future<void> Function(String nextStatus)? onUpdateStatus;

  @override
  Widget build(BuildContext context) {
    final orderLabel =
        delivery.orderNumber.isNotEmpty ? delivery.orderNumber : delivery.orderId;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Đơn: $orderLabel',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text('Trạng thái: ${delivery.status}'),
            if (delivery.deliveryPersonName != null)
              Text('Shipper: ${delivery.deliveryPersonName}'),
            if (onNextStatus != null && onUpdateStatus != null) ...[
              const SizedBox(height: 10),
              FilledButton(
                onPressed: () => onUpdateStatus!(onNextStatus!),
                child: Text('Chuyển sang $onNextStatus'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
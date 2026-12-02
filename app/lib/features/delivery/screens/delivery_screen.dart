import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../auth/state/auth_provider.dart';
import '../../restaurant/models/delivery_person.dart';
import '../models/delivery.dart';
import '../state/delivery_provider.dart';

class DeliveryScreen extends StatefulWidget {
  const DeliveryScreen({super.key, required this.role});

  final String role; // 'Restaurant' hoặc 'DeliveryPerson'

  @override
  State<DeliveryScreen> createState() => _DeliveryScreenState();
}

class _DeliveryScreenState extends State<DeliveryScreen>
    with SingleTickerProviderStateMixin {
  final _orderIdController = TextEditingController();
  late final TabController _tabController;
  List<DeliveryPerson> _shippers = const <DeliveryPerson>[];
  String? _selectedShipperId;

  bool get _isRestaurant => widget.role == 'Restaurant';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _initLoad());
  }

  Future<void> _initLoad() async {
    final provider = context.read<DeliveryProvider>();
    if (_isRestaurant) {
      final shippers = await provider.loadActiveDeliveryPersons();
      await provider.refreshCurrentDelivery();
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
    _tabController.dispose();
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
          if (_isRestaurant)
            IconButton(
              tooltip: 'Tài khoản giao hàng',
              onPressed: () => context.push('/restaurant/delivery-persons'),
              icon: const Icon(Icons.manage_accounts),
            ),
          IconButton(
            onPressed: _initLoad,
            icon: const Icon(Icons.refresh),
          ),
          if (!_isRestaurant)
            IconButton(
              tooltip: 'Đăng xuất',
              onPressed: () => context.read<AuthProvider>().logout(),
              icon: const Icon(Icons.logout),
            ),
        ],
        bottom: _isRestaurant
            ? null
            : TabBar(
                controller: _tabController,
                tabs: const [
                  Tab(text: 'Chưa giao'),
                  Tab(text: 'Giao thành công'),
                ],
              ),
      ),
      body: _isRestaurant
          ? _buildRestaurantView(context, provider)
          : _buildDeliveryPersonView(context, provider),
    );
  }

  Widget _buildRestaurantView(BuildContext context, DeliveryProvider provider) {
    return RefreshIndicator(
      onRefresh: _initLoad,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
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
      ),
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

    return TabBarView(
      controller: _tabController,
      children: [
        _buildOpenTab(context, provider),
        _buildDeliveredTab(context, provider),
      ],
    );
  }

  Widget _buildOpenTab(BuildContext context, DeliveryProvider provider) {
    final active = provider.items
        .where((d) => d.status == 'OutForDelivery')
        .toList();
    final failed = provider.items
        .where((d) => d.status == 'DeliveryFailed')
        .toList();
    return RefreshIndicator(
      onRefresh: () => provider.loadMyDeliveries(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          _sectionTitle(context, 'Đang giao'),
          if (active.isEmpty)
            _emptyRow(context, 'Không có đơn đang giao.')
          else
            for (final item in active) ...[
              _DeliveryCard(
                delivery: item,
                onNextStatus: _nextStatusFor(item.status),
                onUpdateStatus: (nextStatus) =>
                    _updateStatus(context, provider, item, nextStatus),
                onFail: () =>
                    _updateStatus(context, provider, item, 'DeliveryFailed'),
              ),
              const SizedBox(height: 12),
            ],
          const SizedBox(height: 8),
          _sectionTitle(context, 'Giao thất bại'),
          if (failed.isEmpty)
            _emptyRow(context, 'Chưa có đơn giao thất bại.')
          else
            for (final item in failed) ...[
              _DeliveryCard(delivery: item),
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }

  Widget _buildDeliveredTab(BuildContext context, DeliveryProvider provider) {
    final items =
        provider.items.where((d) => d.status == 'Delivered').toList();
    return RefreshIndicator(
      onRefresh: () => provider.loadMyDeliveries(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          if (items.isEmpty)
            _emptyRow(context, 'Chưa có đơn giao thành công.')
          else
            for (final item in items) ...[
              _DeliveryCard(delivery: item),
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          text,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
      );

  Widget _emptyRow(BuildContext context, String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(
          text,
          style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      );

  Future<void> _updateStatus(
    BuildContext context,
    DeliveryProvider provider,
    Delivery item,
    String status,
  ) async {
    final ok = await provider.updateStatus(
      deliveryId: item.id,
      status: status,
    );
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? (status == 'Delivered'
                  ? 'Đã giao hàng thành công.'
                  : 'Đã báo giao thất bại.')
              : (provider.errorMessage ?? 'Cập nhật thất bại'),
        ),
      ),
    );
  }

  String? _nextStatusFor(String current) {
    if (current == 'OutForDelivery') return 'Delivered';
    return null;
  }
}

class _DeliveryCard extends StatelessWidget {
  const _DeliveryCard({
    required this.delivery,
    this.onNextStatus,
    this.onUpdateStatus,
    this.onFail,
  });

  final Delivery delivery;
  final String? onNextStatus;
  final Future<void> Function(String nextStatus)? onUpdateStatus;
  final Future<void> Function()? onFail;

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
            Text('Trạng thái: ${delivery.statusLabel}'),
            if (delivery.deliveryPersonName != null)
              Text('Shipper: ${delivery.deliveryPersonName}'),
            if ((onNextStatus != null && onUpdateStatus != null) ||
                onFail != null) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (onNextStatus != null && onUpdateStatus != null)
                    FilledButton(
                      onPressed: () => onUpdateStatus!(onNextStatus!),
                      child: Text(
                        onNextStatus == 'Delivered'
                            ? 'Giao hàng thành công'
                            : 'Chuyển sang $onNextStatus',
                      ),
                    ),
                  if (onFail != null)
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Theme.of(context).colorScheme.error,
                      ),
                      onPressed: () => onFail!(),
                      child: const Text('Giao thất bại'),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
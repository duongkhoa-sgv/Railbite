import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/admin_models.dart';
import '../state/admin_provider.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminProvider>().loadAll();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quản lý danh mục (Admin)'),
        actions: [
          IconButton(
            onPressed: provider.isLoading ? null : () => provider.loadAll(),
            icon: const Icon(Icons.refresh),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Tàu'),
            Tab(text: 'Ga dừng'),
            Tab(text: 'NV giao hàng'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openCreateDialog(context),
        child: const Icon(Icons.add),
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
                _buildTrainsTab(context, provider),
                _buildStopsTab(context, provider),
                _buildDeliveryPersonsTab(context, provider),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrainsTab(BuildContext context, AdminProvider provider) {
    return ListView.builder(
      itemCount: provider.trains.length,
      itemBuilder: (context, index) {
        final item = provider.trains[index];
        return ListTile(
          title: Text('${item.trainNumber} - ${item.trainName}'),
          subtitle: Text('ID: ${item.id}'),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () => _openTrainDialog(context, existing: item),
              ),
              IconButton(
                icon: const Icon(Icons.delete),
                onPressed: () => provider.removeTrain(item.id),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStopsTab(BuildContext context, AdminProvider provider) {
    return ListView.builder(
      itemCount: provider.stops.length,
      itemBuilder: (context, index) {
        final item = provider.stops[index];
        return ListTile(
          title: Text('${item.stopOrder}. ${item.stationName}'),
          subtitle: Text('Train ID: ${item.trainId} | Stop ID: ${item.id}'),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () => _openStopDialog(context, existing: item),
              ),
              IconButton(
                icon: const Icon(Icons.delete),
                onPressed: () => provider.removeStop(item.id),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDeliveryPersonsTab(BuildContext context, AdminProvider provider) {
    return ListView.builder(
      itemCount: provider.deliveryPersons.length,
      itemBuilder: (context, index) {
        final item = provider.deliveryPersons[index];
        return ListTile(
          title: Text(item.fullName),
          subtitle: Text('${item.phone} • ${item.vehicleInfo}'),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                item.isAvailable ? Icons.check_circle : Icons.cancel,
                size: 18,
              ),
              IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () =>
                    _openDeliveryPersonDialog(context, existing: item),
              ),
              IconButton(
                icon: const Icon(Icons.delete),
                onPressed: () => provider.removeDeliveryPerson(item.id),
              ),
            ],
          ),
        );
      },
    );
  }

  void _openCreateDialog(BuildContext context) {
    switch (_tabController.index) {
      case 0:
        _openTrainDialog(context);
        break;
      case 1:
        _openStopDialog(context);
        break;
      case 2:
        _openDeliveryPersonDialog(context);
        break;
    }
  }

  Future<void> _openTrainDialog(
    BuildContext context, {
    TrainModel? existing,
  }) async {
    final numberCtrl = TextEditingController(text: existing?.trainNumber ?? '');
    final nameCtrl = TextEditingController(text: existing?.trainName ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Thêm tàu' : 'Sửa tàu'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: numberCtrl,
              decoration: const InputDecoration(labelText: 'Số hiệu tàu'),
            ),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Tên tàu'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await context.read<AdminProvider>().saveTrain(
            TrainModel(
              id: existing?.id ?? 0,
              trainNumber: numberCtrl.text.trim(),
              trainName: nameCtrl.text.trim(),
            ),
            isEdit: existing != null,
          );
    }
  }

  Future<void> _openStopDialog(
    BuildContext context, {
    TrainStopModel? existing,
  }) async {
    final trainIdCtrl =
        TextEditingController(text: existing?.trainId.toString() ?? '');
    final stationCtrl =
        TextEditingController(text: existing?.stationName ?? '');
    final orderCtrl =
        TextEditingController(text: existing?.stopOrder.toString() ?? '1');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Thêm ga dừng' : 'Sửa ga dừng'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: trainIdCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Train ID'),
            ),
            TextField(
              controller: stationCtrl,
              decoration: const InputDecoration(labelText: 'Tên ga dừng'),
            ),
            TextField(
              controller: orderCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Thứ tự dừng'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await context.read<AdminProvider>().saveStop(
            TrainStopModel(
              id: existing?.id ?? 0,
              trainId: int.tryParse(trainIdCtrl.text.trim()) ?? 0,
              stationName: stationCtrl.text.trim(),
              stopOrder: int.tryParse(orderCtrl.text.trim()) ?? 0,
            ),
            isEdit: existing != null,
          );
    }
  }

  Future<void> _openDeliveryPersonDialog(
    BuildContext context, {
    DeliveryPersonModel? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.fullName ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final vehicleCtrl = TextEditingController(text: existing?.vehicleInfo ?? '');
    bool available = existing?.isAvailable ?? true;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocalState) => AlertDialog(
          title: Text(
            existing == null ? 'Thêm NV giao hàng' : 'Sửa NV giao hàng',
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Họ tên'),
              ),
              TextField(
                controller: phoneCtrl,
                decoration: const InputDecoration(labelText: 'Số điện thoại'),
              ),
              TextField(
                controller: vehicleCtrl,
                decoration: const InputDecoration(labelText: 'Thông tin xe'),
              ),
              SwitchListTile(
                title: const Text('Sẵn sàng giao'),
                value: available,
                onChanged: (v) => setLocalState(() => available = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );
    if (ok == true && context.mounted) {
      await context.read<AdminProvider>().saveDeliveryPerson(
            DeliveryPersonModel(
              id: existing?.id ?? 0,
              fullName: nameCtrl.text.trim(),
              phone: phoneCtrl.text.trim(),
              vehicleInfo: vehicleCtrl.text.trim(),
              isAvailable: available,
            ),
            isEdit: existing != null,
          );
    }
  }
}
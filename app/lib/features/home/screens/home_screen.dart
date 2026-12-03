import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/state_views.dart';
import '../../auth/state/auth_provider.dart';
import '../data/trains_api.dart';
import '../models/train.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TrainsApi _api = TrainsApi();
  late Future<List<Train>> _trainsFuture;
  TrainStop? _selectedStop;

  @override
  void initState() {
    super.initState();
    _trainsFuture = _api.getTrains();
  }

  void _reload() {
    setState(() {
      _trainsFuture = _api.getTrains();
      _selectedStop = null;
    });
  }

  Future<void> _refresh() async {
    _reload();
    await _trainsFuture;
  }

  void _selectStop(TrainStop stop) {
    setState(() => _selectedStop = stop);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final balance = user?.walletBalance;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Railbite'),
        actions: [
          IconButton(
            tooltip: 'Đơn hàng của tôi',
            onPressed: () => context.push('/home/orders'),
            icon: const Icon(Icons.receipt_long_outlined),
          ),
          IconButton(
            tooltip: 'Vé của tôi',
            onPressed: () => context.push('/home/tickets'),
            icon: const Icon(Icons.confirmation_number_outlined),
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
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<Train>>(
          future: _trainsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return ErrorState(
                message: 'Không tải được danh sách tàu.',
                onRetry: _reload,
              );
            }

            final trains = snapshot.data ?? const <Train>[];
            if (trains.isEmpty) {
              return const EmptyState(
                icon: Icons.train,
                message: 'Chưa có chuyến tàu nào.',
              );
            }

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: colors.primaryContainer,
                          foregroundColor: colors.onPrimaryContainer,
                          child: const Icon(Icons.person),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user?.name ?? 'Hành khách',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                user?.email ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: colors.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                        if (balance != null) ...[
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'Số dư',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(color: colors.onSurfaceVariant),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${balance.toStringAsFixed(0)} đ',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                      color: colors.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Chọn ga nhận món',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                ...trains.map(
                  (train) => _TrainCard(
                    train: train,
                    selectedStop: _selectedStop,
                    onSelect: _selectStop,
                  ),
                ),
              ],
            );
          },
        ),
      ),
      bottomNavigationBar: _selectedStop == null
          ? null
          : DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border(
                  top: BorderSide(
                    color: colors.outlineVariant.withValues(alpha: 0.5),
                  ),
                ),
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _selectedStop!.isDeliveryAvailable
                          ? () => context.push(Uri(path: '/home/foods', queryParameters: {'station': _selectedStop!.stationName}).toString())
                          : null,
                      icon: const Icon(Icons.restaurant),
                      label: Text(
                        _selectedStop!.isDeliveryAvailable
                            ? 'Đặt món tại ${_selectedStop!.stationName}'
                            : 'Ga này không hỗ trợ giao món',
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

class _TrainCard extends StatelessWidget {
  const _TrainCard({
    required this.train,
    required this.selectedStop,
    required this.onSelect,
  });

  final Train train;
  final TrainStop? selectedStop;
  final ValueChanged<TrainStop> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.train, size: 20, color: colors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${train.trainNumber} · ${train.trainName}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: train.stops.map((stop) {
                return ChoiceChip(
                  label: Text('${stop.stationName} · ${stop.timeLabel}'),
                  selected: selectedStop?.id == stop.id,
                  onSelected: (_) => onSelect(stop),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

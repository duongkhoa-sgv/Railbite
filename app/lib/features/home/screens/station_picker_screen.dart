import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/state_views.dart';
import '../../cart/state/cart_provider.dart';
import '../data/trains_api.dart';
import '../models/train.dart';

class StationPickerScreen extends StatefulWidget {
  const StationPickerScreen({super.key});

  @override
  State<StationPickerScreen> createState() => _StationPickerScreenState();
}

class _StationPickerScreenState extends State<StationPickerScreen> {
  final TrainsApi _api = TrainsApi();
  late Future<List<Train>> _future;
  TrainStop? _selected;

  @override
  void initState() {
    super.initState();
    _future = _api.getTrains();
    _selected = context.read<CartProvider>().selectedStation;
  }

  void _reload() => setState(() => _future = _api.getTrains());

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Chọn ga nhận món')),
      body: FutureBuilder<List<Train>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return ErrorState(
              message: 'Không tải được danh sách ga.',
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
              Text(
                'Chọn ga bạn muốn nhận món',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              ...trains.map(
                (train) => _TrainStationCard(
                  train: train,
                  selectedStop: _selected,
                  onSelect: (stop) => setState(() => _selected = stop),
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border(
            top: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.5)),
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _selected == null
                    ? null
                    : () => Navigator.of(context).pop(_selected),
                icon: const Icon(Icons.check),
                label: Text(
                  _selected == null
                      ? 'Chọn một ga bên trên'
                      : 'Xác nhận ${_selected!.stationName}',
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TrainStationCard extends StatelessWidget {
  const _TrainStationCard({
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
                  label: Text(
                    stop.timeLabel == null
                        ? stop.stationName
                        : '${stop.stationName} · ${stop.timeLabel}',
                  ),
                  selected: selectedStop?.id == stop.id,
                  onSelected: stop.isDeliveryAvailable
                      ? (_) => onSelect(stop)
                      : null,
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

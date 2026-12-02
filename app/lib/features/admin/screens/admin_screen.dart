import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../core/widgets/state_views.dart';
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
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminProvider>().loadAll();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String _shortId(String id) => id.length > 8 ? id.substring(0, 8) : id;

  String _trainLabel(AdminProvider provider, String trainId) {
    for (final train in provider.trains) {
      if (train.id == trainId) {
        return '${train.trainNumber} - ${train.trainName}';
      }
    }
    return 'Tàu ${_shortId(trainId)}';
  }

  int _nextStopOrder(AdminProvider provider) {
    var max = 0;
    for (final stop in provider.stops) {
      if (stop.stopOrder > max) max = stop.stopOrder;
    }
    return max + 1;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quản lý tàu'),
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
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrainsTab(BuildContext context, AdminProvider provider) {
    final colors = Theme.of(context).colorScheme;
    if (provider.trains.isEmpty) {
      return EmptyState(
        icon: Icons.train,
        message: 'Chưa có tàu nào.',
        actionLabel: 'Thêm tàu',
        onAction: () => _openTrainDialog(context),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: provider.trains.length,
      itemBuilder: (context, index) {
        final item = provider.trains[index];
        final stopCount =
            provider.stops.where((stop) => stop.trainId == item.id).length;
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.train, color: colors.onPrimaryContainer),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.trainNumber,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.trainName,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Chip(
                        label: Text('$stopCount ga dừng'),
                        visualDensity: VisualDensity.compact,
                        side: BorderSide.none,
                        backgroundColor: colors.secondaryContainer,
                        labelStyle:
                            Theme.of(context).textTheme.labelSmall?.copyWith(
                                  color: colors.onSecondaryContainer,
                                  fontWeight: FontWeight.w600,
                                ),
                      ),
                    ],
                  ),
                ),
                Column(
                  children: [
                    IconButton(
                      tooltip: 'Sửa tàu',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () =>
                          _openTrainDialog(context, existing: item),
                    ),
                    IconButton(
                      tooltip: 'Xóa tàu',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => provider.removeTrain(item.id),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _deliveryChip(BuildContext context, bool available) {
    final colors = Theme.of(context).colorScheme;
    return Chip(
      label: Text(available ? 'Giao món' : 'Không giao'),
      visualDensity: VisualDensity.compact,
      side: BorderSide.none,
      backgroundColor:
          available ? colors.secondaryContainer : colors.surfaceContainerHighest,
      labelStyle: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: available ? colors.onSecondaryContainer : colors.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
    );
  }

  Widget _timeRow(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 15, color: colors.outline),
        const SizedBox(width: 6),
        Text(
          '$label: ',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
        ),
        Expanded(
          child: Text(value, style: Theme.of(context).textTheme.bodySmall),
        ),
      ],
    );
  }

  Widget _buildStopsTab(BuildContext context, AdminProvider provider) {
    final colors = Theme.of(context).colorScheme;
    if (provider.stops.isEmpty) {
      return EmptyState(
        icon: Icons.location_on_outlined,
        message: 'Chưa có ga dừng nào.',
        actionLabel: 'Thêm ga dừng',
        onAction: () => _openStopDialog(context),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: provider.stops.length,
      itemBuilder: (context, index) {
        final item = provider.stops[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: colors.primaryContainer,
                  foregroundColor: colors.onPrimaryContainer,
                  child: Text(
                    '${item.stopOrder}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.stationName,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          _deliveryChip(context, item.isDeliveryAvailable),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _trainLabel(provider, item.trainId),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(height: 8),
                      _timeRow(
                        context,
                        Icons.north_east,
                        'Xuất phát',
                        item.departureLabel,
                      ),
                      const SizedBox(height: 4),
                      _timeRow(
                        context,
                        Icons.south_west,
                        'Dừng',
                        item.arrivalLabel,
                      ),
                    ],
                  ),
                ),
                Column(
                  children: [
                    IconButton(
                      tooltip: 'Sửa ga',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _openStopDialog(context, existing: item),
                    ),
                    IconButton(
                      tooltip: 'Xóa ga',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => provider.removeStop(item.trainId, item.id),
                    ),
                  ],
                ),
              ],
            ),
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
            const SizedBox(height: 12),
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
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await context.read<AdminProvider>().saveTrain(
            TrainModel(
              id: existing?.id ?? '',
              trainNumber: numberCtrl.text.trim(),
              trainName: nameCtrl.text.trim(),
            ),
            isEdit: existing != null,
          );
    }
  }

  String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/'
      '${d.month.toString().padLeft(2, '0')}/${d.year}';

  String _fmtTime(int hour, int minute) =>
      '${hour.toString().padLeft(2, '0')}:'
      '${minute.toString().padLeft(2, '0')}';

  DateTime? _parseDmy(String s) {
    final m = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$').firstMatch(s.trim());
    if (m == null) return null;
    return DateTime(
      int.parse(m.group(3)!),
      int.parse(m.group(2)!),
      int.parse(m.group(1)!),
    );
  }

  TimeOfDay? _parseHm(String s) {
    final m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(s.trim());
    if (m == null) return null;
    final hour = int.parse(m.group(1)!);
    final minute = int.parse(m.group(2)!);
    if (hour > 23 || minute > 59) return null;
    return TimeOfDay(hour: hour, minute: minute);
  }

  /// Kết hợp ngày "dd/MM/yyyy" + giờ "HH:mm" thành ISO "yyyy-MM-ddTHH:mm:ss".
  /// Trả null khi cả 2 trống; cả 2 phải hợp lệ nếu có 1 trong 2.
  String? _isoOf(String dateText, String timeText) {
    if (dateText.isEmpty && timeText.isEmpty) return null;
    final d = _parseDmy(dateText);
    final t = _parseHm(timeText);
    if (d == null || t == null) return null;
    return '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}T'
        '${_fmtTime(t.hour, t.minute)}:00';
  }

  /// Kiểm tra trước khi đóng dialog; trả về thông báo lỗi (null = hợp lệ).
  String? _stopValidationError(
    String? trainId,
    String station,
    String depDate,
    String depTime,
    String arrDate,
    String arrTime,
    String? existingDepIso,
    String? existingArrIso,
  ) {
    if (trainId == null) return 'Chưa có tàu để gán ga dừng.';
    if (station.trim().isEmpty) return 'Nhập tên ga dừng.';
    if ((depDate.isEmpty) != (depTime.isEmpty) ||
        (depDate.isNotEmpty && _isoOf(depDate, depTime) == null)) {
      return 'Chọn đủ ngày và giờ xuất phát (HH:mm).';
    }
    if ((arrDate.isEmpty) != (arrTime.isEmpty) ||
        (arrDate.isNotEmpty && _isoOf(arrDate, arrTime) == null)) {
      return 'Chọn đủ ngày và giờ dừng (HH:mm).';
    }
    final dep = _combinedDate(depDate, depTime);
    if (dep != null) {
      final err = _pastTimeError(dep, existingDepIso, 'Giờ xuất phát');
      if (err != null) return err;
    }
    final arr = _combinedDate(arrDate, arrTime);
    if (arr != null) {
      final err = _pastTimeError(arr, existingArrIso, 'Giờ dừng');
      if (err != null) return err;
    }
    return null;
  }

  DateTime? _combinedDate(String dateText, String timeText) {
    final date = _parseDmy(dateText);
    final time = _parseHm(timeText);
    if (date == null || time == null) return null;
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  String? _pastTimeError(DateTime value, String? existingIso, String label) {
    final existing = existingIso == null ? null : DateTime.tryParse(existingIso);
    if (existing != null && value == existing) return null;
    if (value.isBefore(DateTime.now())) {
      return '$label không được ở quá khứ.';
    }
    return null;
  }

  void _prefillFromIso(
    String? iso,
    TextEditingController dateCtrl,
    TextEditingController timeCtrl,
  ) {
    if (iso == null || iso.length < 16 || !iso.contains('T')) return;
    final date = iso.substring(0, 10);
    dateCtrl.text = '${date.substring(8, 10)}/${date.substring(5, 7)}/'
        '${date.substring(0, 4)}';
    timeCtrl.text = iso.substring(11, 16);
  }

  Future<void> _openStopDialog(
    BuildContext context, {
    TrainStopModel? existing,
  }) async {
    final provider = context.read<AdminProvider>();
    final trains = provider.trains;
    String? trainId =
        existing?.trainId ?? (trains.isNotEmpty ? trains.first.id : null);
    final stationCtrl =
        TextEditingController(text: existing?.stationName ?? '');
    final orderCtrl = TextEditingController(
      text: existing?.stopOrder.toString() ?? _nextStopOrder(provider).toString(),
    );
    final depDateCtrl = TextEditingController();
    final depTimeCtrl = TextEditingController();
    final arrDateCtrl = TextEditingController();
    final arrTimeCtrl = TextEditingController();
    var isDelivery = existing?.isDeliveryAvailable ?? true;
    _prefillFromIso(existing?.departureTime, depDateCtrl, depTimeCtrl);
    _prefillFromIso(existing?.arrivalTime, arrDateCtrl, arrTimeCtrl);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final errorText = ValueNotifier<String?>(null);

        Future<void> pickDate(TextEditingController c) async {
          final today = DateUtils.dateOnly(DateTime.now());
          final last = DateTime(2100);
          var initial = _parseDmy(c.text) ?? today;
          if (initial.isBefore(today)) initial = today;
          if (initial.isAfter(last)) initial = last;
          final picked = await showDatePicker(
            context: ctx,
            initialDate: initial,
            firstDate: today,
            lastDate: last,
          );
          if (picked != null) {
            c.text = _fmtDate(picked);
            errorText.value = null;
          }
        }

        Future<void> pickTime(TextEditingController c) async {
          final picked = await showTimePicker(
            context: ctx,
            initialTime: _parseHm(c.text) ?? TimeOfDay.now(),
          );
          if (picked != null) {
            c.text = _fmtTime(picked.hour, picked.minute);
            errorText.value = null;
          }
        }

        Widget cell(
          String label,
          TextEditingController c,
          VoidCallback onTap,
          IconData icon, {
          double width = 120,
        }) {
          return SizedBox(
            width: width,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label, style: Theme.of(ctx).textTheme.bodySmall),
                const SizedBox(height: 4),
                InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(4),
                  child: InputDecorator(
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 8,
                      ),
                      border: const OutlineInputBorder(),
                      suffixIcon: Icon(icon, size: 14),
                    ),
                    child: ValueListenableBuilder<TextEditingValue>(
                      valueListenable: c,
                      builder: (context, value, _) {
                        return Text(
                          value.text.isEmpty ? 'Chọn…' : value.text,
                          style: Theme.of(ctx).textTheme.bodySmall,
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return AlertDialog(
          title: Text(existing == null ? 'Thêm ga dừng' : 'Sửa ga dừng'),
          content: StatefulBuilder(
            builder: (ctx, setLocalState) {
              final colors = Theme.of(ctx).colorScheme;
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              if (trains.isEmpty)
                const Text('Chưa có tàu nào. Hãy thêm tàu trước.')
              else
                DropdownButtonFormField<String>(
                  initialValue: trainId,
                  decoration: const InputDecoration(labelText: 'Tàu'),
                  items: [
                    for (final train in trains)
                      DropdownMenuItem(
                        value: train.id,
                        child: Text(
                          '${train.trainNumber} - ${train.trainName}',
                        ),
                      ),
                  ],
                  onChanged: (value) => trainId = value,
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
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        cell(
                          'Ngày xuất phát',
                          depDateCtrl,
                          () => pickDate(depDateCtrl),
                          Icons.calendar_today,
                          width: 132,
                        ),
                        const SizedBox(width: 8),
                        cell(
                          'Giờ xuất phát',
                          depTimeCtrl,
                          () => pickTime(depTimeCtrl),
                          Icons.access_time,
                          width: 104,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        cell(
                          'Ngày dừng',
                          arrDateCtrl,
                          () => pickDate(arrDateCtrl),
                          Icons.calendar_today,
                          width: 132,
                        ),
                        const SizedBox(width: 8),
                        cell(
                          'Giờ dừng',
                          arrTimeCtrl,
                          () => pickTime(arrTimeCtrl),
                          Icons.access_time,
                          width: 104,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Giao món tại ga này'),
                value: isDelivery,
                onChanged: (value) => setLocalState(() => isDelivery = value),
              ),
              ValueListenableBuilder<String?>(
                valueListenable: errorText,
                builder: (context, value, _) {
                  if (value == null) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      value,
                      style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                            color: Theme.of(ctx).colorScheme.error,
                          ),
                    ),
                  );
                },
              ),
                ],
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () {
                final err = _stopValidationError(
                  trainId,
                  stationCtrl.text,
                  depDateCtrl.text,
                  depTimeCtrl.text,
                  arrDateCtrl.text,
                  arrTimeCtrl.text,
                  existing?.departureTime,
                  existing?.arrivalTime,
                );
                if (err != null) {
                  errorText.value = err;
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: const Text('Lưu'),
            ),
          ],
        );
      },
    );
    if (ok == true && context.mounted && trainId != null) {
      await provider.saveStop(
        TrainStopModel(
          id: existing?.id ?? '',
          trainId: trainId!,
          stationName: stationCtrl.text.trim(),
          stopOrder: int.tryParse(orderCtrl.text.trim()) ?? 0,
          departureTime: _isoOf(depDateCtrl.text, depTimeCtrl.text),
          arrivalTime: _isoOf(arrDateCtrl.text, arrTimeCtrl.text),
          isDeliveryAvailable: isDelivery,
        ),
        isEdit: existing != null,
      );
    }
  }
}
